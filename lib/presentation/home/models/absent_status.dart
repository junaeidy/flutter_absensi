class AbsentStatus {
  final bool isCheckedin;
  final bool isCheckedout;
  final String? timeIn;
  final String? timeOut;

  AbsentStatus({
    required this.isCheckedin,
    required this.isCheckedout,
    this.timeIn,
    this.timeOut,
  });
}
