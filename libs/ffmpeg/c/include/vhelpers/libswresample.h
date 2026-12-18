#ifndef VFFMPEG_SWRESAMPLE_HELPERS_H
#define VFFMPEG_SWRESAMPLE_HELPERS_H

#include <libavutil/channel_layout.h>
#include <libavutil/frame.h>
#include <libswresample/swresample.h>

static inline int vff_swr_alloc_set_opts(
    SwrContext **pswr,
    int out_channels,
    enum AVSampleFormat out_sample_fmt,
    int out_sample_rate,
    int in_channels,
    enum AVSampleFormat in_sample_fmt,
    int in_sample_rate
) {
  AVChannelLayout out_ch = {0};
  AVChannelLayout in_ch = {0};
  av_channel_layout_default(&out_ch, out_channels);
  av_channel_layout_default(&in_ch, in_channels);
  int ret = swr_alloc_set_opts2(
      pswr,
      &out_ch, out_sample_fmt, out_sample_rate,
      &in_ch, in_sample_fmt, in_sample_rate,
      0, NULL
  );
  av_channel_layout_uninit(&out_ch);
  av_channel_layout_uninit(&in_ch);
  return ret;
}

static inline int vff_swr_convert_frame_buffers(
    SwrContext *swr,
    AVFrame *out_frame,
    const AVFrame *in_frame
) {
  const uint8_t **in_data = in_frame ? (const uint8_t **)in_frame->extended_data : NULL;
  int in_samples = in_frame ? in_frame->nb_samples : 0;
  return swr_convert(
      swr,
      out_frame->extended_data,
      out_frame->nb_samples,
      in_data,
      in_samples
  );
}

#endif
