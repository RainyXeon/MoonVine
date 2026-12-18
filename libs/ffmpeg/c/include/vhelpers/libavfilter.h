#ifndef VFFMPEG_FILTER_HELPERS_H
#define VFFMPEG_FILTER_HELPERS_H

#include <stdio.h>
#include <libavfilter/avfilter.h>
#include <libavfilter/buffersink.h>
#include <libavfilter/buffersrc.h>
#include <libavutil/avutil.h>
#include <libavutil/channel_layout.h>
#include <libavutil/error.h>
#include <libavutil/opt.h>
#include <libavutil/samplefmt.h>

static inline int vff_filter_build_audio_graph(
    AVFilterGraph **out_graph,
    AVFilterContext **out_src,
    AVFilterContext **out_sink,
    int in_sample_rate,
    enum AVSampleFormat in_sample_fmt,
    int in_channels,
    int out_sample_rate,
    enum AVSampleFormat out_sample_fmt,
    int out_channels,
    const char *filter_descr
) {
  int ret = 0;
  char args[256];
  char in_ch_name[64];
  char out_ch_name[64];
  char full_spec[1024];
  AVChannelLayout in_ch = {0};
  AVChannelLayout out_ch = {0};
  AVFilterGraph *graph = NULL;
  AVFilterContext *src_ctx = NULL;
  AVFilterContext *sink_ctx = NULL;
  AVFilterInOut *outputs = NULL;
  AVFilterInOut *inputs = NULL;

  const AVFilter *abuffer = avfilter_get_by_name("abuffer");
  const AVFilter *abuffersink = avfilter_get_by_name("abuffersink");
  if (!abuffer || !abuffersink) {
    return AVERROR_FILTER_NOT_FOUND;
  }

  graph = avfilter_graph_alloc();
  if (!graph) {
    return AVERROR(ENOMEM);
  }

  av_channel_layout_default(&in_ch, in_channels);
  av_channel_layout_describe(&in_ch, in_ch_name, sizeof(in_ch_name));
  av_channel_layout_uninit(&in_ch);

  const char *in_fmt_name = av_get_sample_fmt_name(in_sample_fmt);
  snprintf(
      args,
      sizeof(args),
      "time_base=1/%d:sample_rate=%d:sample_fmt=%s:channel_layout=%s",
      in_sample_rate,
      in_sample_rate,
      in_fmt_name ? in_fmt_name : "fltp",
      in_ch_name
  );

  ret = avfilter_graph_create_filter(&src_ctx, abuffer, "in", args, NULL, graph);
  if (ret < 0) goto fail;

  ret = avfilter_graph_create_filter(&sink_ctx, abuffersink, "out", NULL, NULL, graph);
  if (ret < 0) goto fail;

  av_channel_layout_default(&out_ch, out_channels);
  av_channel_layout_describe(&out_ch, out_ch_name, sizeof(out_ch_name));
  av_channel_layout_uninit(&out_ch);

  const char *out_fmt_name = av_get_sample_fmt_name(out_sample_fmt);
  const char *user_spec = (filter_descr && filter_descr[0] != '\0') ? filter_descr : "anull";

  int written = snprintf(
      full_spec,
      sizeof(full_spec),
      "%s,aformat=sample_fmts=%s:sample_rates=%d:channel_layouts=%s",
      user_spec,
      out_fmt_name ? out_fmt_name : "s16",
      out_sample_rate,
      out_ch_name
  );
  if (written < 0 || (size_t)written >= sizeof(full_spec)) {
    ret = AVERROR(EINVAL);
    goto fail;
  }

  outputs = avfilter_inout_alloc();
  inputs = avfilter_inout_alloc();
  if (!outputs || !inputs) {
    ret = AVERROR(ENOMEM);
    goto fail;
  }

  outputs->name = av_strdup("in");
  outputs->filter_ctx = src_ctx;
  outputs->pad_idx = 0;
  outputs->next = NULL;

  inputs->name = av_strdup("out");
  inputs->filter_ctx = sink_ctx;
  inputs->pad_idx = 0;
  inputs->next = NULL;

  ret = avfilter_graph_parse_ptr(graph, full_spec, &inputs, &outputs, NULL);
  if (ret < 0) goto fail;

  ret = avfilter_graph_config(graph, NULL);
  if (ret < 0) goto fail;

  avfilter_inout_free(&inputs);
  avfilter_inout_free(&outputs);

  *out_graph = graph;
  *out_src = src_ctx;
  *out_sink = sink_ctx;
  return 0;

fail:
  avfilter_inout_free(&inputs);
  avfilter_inout_free(&outputs);
  avfilter_graph_free(&graph);
  return ret;
}


static inline int vff_filter_send_command(
    AVFilterGraph *graph,
    const char *target,
    const char *cmd,
    const char *arg
) {
  if (!graph) return AVERROR(EINVAL);
  return avfilter_graph_send_command(graph, target, cmd, arg, NULL, 0, 0);
}

#endif
