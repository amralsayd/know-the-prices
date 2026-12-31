import 'ffmpeg_session.dart';

/// Always fails: the app records 16 kHz WAV, so nothing is ever converted.
class FFmpegKit {
  static Future<FFmpegSession> executeWithArguments(List<String> arguments) async =>
      FFmpegSession();
}
