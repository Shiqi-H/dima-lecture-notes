/// 75 seconds -> "1:15", one hour more -> "1:01:15".
String formatDuration(Duration d) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final seconds = twoDigits(d.inSeconds % 60);
  if (d.inHours == 0) return '${d.inMinutes}:$seconds';
  return '${d.inHours}:${twoDigits(d.inMinutes % 60)}:$seconds';
}
