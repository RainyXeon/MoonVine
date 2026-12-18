#ifndef VFFMPEG_FORMAT_HELPERS_H
#define VFFMPEG_FORMAT_HELPERS_H

#include <libavcodec/codec_id.h>
#include <libavcodec/codec_par.h>
#include <libavformat/avformat.h>
#include <libavformat/avio.h>
#include <libavutil/avutil.h>
#include <libavutil/rational.h>

static inline unsigned int vff_fmt_nb_streams(const AVFormatContext *ic) {
  return ic ? ic->nb_streams : 0;
}

static inline int64_t vff_fmt_duration(const AVFormatContext *ic) {
  return ic ? ic->duration : AV_NOPTS_VALUE;
}

static inline int64_t vff_fmt_bit_rate(const AVFormatContext *ic) {
  return ic ? ic->bit_rate : 0;
}

static inline AVStream *vff_fmt_stream(const AVFormatContext *ic, int index) {
  if (!ic || index < 0 || (unsigned int)index >= ic->nb_streams) {
    return NULL;
  }
  return ic->streams[index];
}

static inline AVCodecParameters *vff_stream_codecpar(const AVStream *st) {
  return st ? st->codecpar : NULL;
}

static inline AVRational vff_stream_time_base(const AVStream *st) {
  return st ? st->time_base : (AVRational){0, 1};
}

static inline int64_t vff_stream_duration(const AVStream *st) {
  return st ? st->duration : AV_NOPTS_VALUE;
}

static inline int64_t vff_stream_start_time(const AVStream *st) {
  return st ? st->start_time : AV_NOPTS_VALUE;
}

static inline enum AVMediaType vff_codecpar_codec_type(const AVCodecParameters *par) {
  return par ? par->codec_type : AVMEDIA_TYPE_UNKNOWN;
}

static inline enum AVCodecID vff_codecpar_codec_id(const AVCodecParameters *par) {
  return par ? par->codec_id : AV_CODEC_ID_NONE;
}

static inline int vff_codecpar_sample_rate(const AVCodecParameters *par) {
  return par ? par->sample_rate : 0;
}

static inline int vff_codecpar_channels(const AVCodecParameters *par) {
  return par ? par->ch_layout.nb_channels : 0;
}

static inline int vff_codecpar_format(const AVCodecParameters *par) {
  return par ? par->format : -1;
}

static inline int64_t vff_codecpar_bit_rate(const AVCodecParameters *par) {
  return par ? par->bit_rate : 0;
}

static inline void vff_fmt_set_pb(AVFormatContext *ic, AVIOContext *pb, int custom_io) {
  if (!ic) return;
  ic->pb = pb;
  if (custom_io) {
    ic->flags |= AVFMT_FLAG_CUSTOM_IO;
  }
}

#endif
