// 考试前一天 9 点提醒，来不及就一小时后；没设考试或者考完了就明天
DateTime remindAt(DateTime? exam, DateTime now) {
  if (exam == null || exam.isBefore(now)) {
    return now.add(const Duration(days: 1));
  }
  // exam 是当天 9 点
  final dayBefore = DateTime(exam.year, exam.month, exam.day - 1, 9);
  if (dayBefore.isAfter(now)) return dayBefore;
  return now.add(const Duration(hours: 1));
}
