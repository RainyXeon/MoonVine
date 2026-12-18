#ifndef VFFMPEG_CODEC_HELPERS_H
#define VFFMPEG_CODEC_HELPERS_H

#include <string.h>
#include <libavcodec/avcodec.h>
#include <libavcodec/codec.h>
#include <libavcodec/codec_id.h>
#include <libavcodec/codec_par.h>
#include <libavcodec/packet.h>
#include <libavutil/channel_layout.h>
#include <libavutil/error.h>
#include <libavutil/mem.h>
#include <libavutil/opt.h>

static inline const char *vff_codec_name(const AVCodec *codec) {
  return codec ? codec->name : NULL;
}

static inline enum AVCodecID vff_codec_id(const AVCodec *codec) {
  return codec ? codec->id : AV_CODEC_ID_NONE;
}

static inline int vff_codec_ctx_sample_rate(const AVCodecContext *ctx) {
  return ctx ? ctx->sample_rate : 0;
}

static inline int vff_codec_ctx_channels(const AVCodecContext *ctx) {
  return ctx ? ctx->ch_layout.nb_channels : 0;
}

static inline int vff_codec_ctx_frame_size(const AVCodecContext *ctx) {
  return ctx ? ctx->frame_size : 0;
}

static inline enum AVSampleFormat vff_codec_ctx_sample_fmt(const AVCodecContext *ctx) {
  return ctx ? ctx->sample_fmt : AV_SAMPLE_FMT_NONE;
}

static inline int vff_codec_ctx_setup_audio_encoder(
    AVCodecContext *ctx,
    enum AVSampleFormat sample_fmt,
    int sample_rate,
    int nb_channels,
    int64_t bit_rate
) {
  if (!ctx) return AVERROR(EINVAL);

  ctx->sample_fmt = sample_fmt;
  ctx->sample_rate = sample_rate;
  ctx->bit_rate = bit_rate;
  ctx->time_base = (AVRational){1, sample_rate};

  av_channel_layout_uninit(&ctx->ch_layout);
  av_channel_layout_default(&ctx->ch_layout, nb_channels);
  return 0;
}

static inline int vff_codec_ctx_setup_audio_decoder(
    AVCodecContext *ctx,
    enum AVSampleFormat sample_fmt,
    int sample_rate,
    int nb_channels
) {
  if (!ctx) return AVERROR(EINVAL);

  ctx->sample_fmt = sample_fmt;
  ctx->sample_rate = sample_rate;
  ctx->time_base = (AVRational){1, sample_rate};

  av_channel_layout_uninit(&ctx->ch_layout);
  av_channel_layout_default(&ctx->ch_layout, nb_channels);
  return 0;
}

static inline int vff_codec_ctx_copy_extradata(AVCodecContext *dst, const AVCodecContext *src) {
  if (!dst || !src || !src->extradata || src->extradata_size <= 0) {
    return 0;
  }
  av_freep(&dst->extradata);
  dst->extradata = (uint8_t *)av_mallocz((size_t)src->extradata_size + AV_INPUT_BUFFER_PADDING_SIZE);
  if (!dst->extradata) {
    return AVERROR(ENOMEM);
  }
  memcpy(dst->extradata, src->extradata, (size_t)src->extradata_size);
  dst->extradata_size = src->extradata_size;
  return 0;
}

static inline uint8_t *vff_packet_data(const AVPacket *pkt) {
  return pkt ? pkt->data : NULL;
}

static inline int vff_packet_size(const AVPacket *pkt) {
  return pkt ? pkt->size : 0;
}

static inline int64_t vff_packet_pts(const AVPacket *pkt) {
  return pkt ? pkt->pts : AV_NOPTS_VALUE;
}

static inline void vff_packet_set_pts(AVPacket *pkt, int64_t pts) {
  if (pkt) {
    pkt->pts = pts;
  }
}

static inline int64_t vff_packet_dts(const AVPacket *pkt) {
  return pkt ? pkt->dts : AV_NOPTS_VALUE;
}

static inline void vff_packet_set_dts(AVPacket *pkt, int64_t dts) {
  if (pkt) {
    pkt->dts = dts;
  }
}

static inline int64_t vff_packet_duration(const AVPacket *pkt) {
  return pkt ? pkt->duration : 0;
}

static inline void vff_packet_set_duration(AVPacket *pkt, int64_t duration) {
  if (pkt) {
    pkt->duration = duration;
  }
}

static inline int vff_packet_stream_index(const AVPacket *pkt) {
  return pkt ? pkt->stream_index : -1;
}

static inline void vff_packet_set_stream_index(AVPacket *pkt, int idx) {
  if (pkt) {
    pkt->stream_index = idx;
  }
}

// Stubs for unused subtitle charset conversion in
void *libiconv_open(const char *tocode, const char *fromcode) {
  (void)tocode;
  (void)fromcode;
  return (void *)-1;
}

size_t libiconv(void *cd, char **inbuf, size_t *inbytesleft, char **outbuf, size_t *outbytesleft) {
  (void)cd;
  (void)inbuf;
  (void)inbytesleft;
  (void)outbuf;
  (void)outbytesleft;
  return (size_t)-1;
}

int libiconv_close(void *cd) {
  (void)cd;
  return 0;
}
#endif