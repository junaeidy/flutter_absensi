import 'dart:convert';

/// Model untuk response leave status
class LeaveStatusResponseModel {
  final bool? onLeave;
  final LeaveStatusInfo? leaveInfo;

  LeaveStatusResponseModel({
    this.onLeave,
    this.leaveInfo,
  });

  factory LeaveStatusResponseModel.fromJson(String str) =>
      LeaveStatusResponseModel.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory LeaveStatusResponseModel.fromMap(Map<String, dynamic> json) =>
      LeaveStatusResponseModel(
        onLeave: json['on_leave'],
        leaveInfo: json['leave_info'] == null
            ? null
            : LeaveStatusInfo.fromMap(json['leave_info']),
      );

  Map<String, dynamic> toMap() => {
        'on_leave': onLeave,
        'leave_info': leaveInfo?.toMap(),
      };
}

/// Model untuk informasi leave status
class LeaveStatusInfo {
  final int? id;
  final String? leaveType;
  final String? startDate;
  final String? endDate;
  final String? reason;

  LeaveStatusInfo({
    this.id,
    this.leaveType,
    this.startDate,
    this.endDate,
    this.reason,
  });

  factory LeaveStatusInfo.fromJson(String str) =>
      LeaveStatusInfo.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory LeaveStatusInfo.fromMap(Map<String, dynamic> json) =>
      LeaveStatusInfo(
        id: json['id'],
        leaveType: json['leave_type'],
        startDate: json['start_date'],
        endDate: json['end_date'],
        reason: json['reason'],
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'leave_type': leaveType,
        'start_date': startDate,
        'end_date': endDate,
        'reason': reason,
      };
}
