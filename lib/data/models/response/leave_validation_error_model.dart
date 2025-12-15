import 'dart:convert';

/// Model untuk error response saat user dalam periode cuti
class LeaveValidationErrorModel {
  final String? message;
  final LeaveInfo? leaveInfo;

  LeaveValidationErrorModel({
    this.message,
    this.leaveInfo,
  });

  factory LeaveValidationErrorModel.fromJson(String str) =>
      LeaveValidationErrorModel.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory LeaveValidationErrorModel.fromMap(Map<String, dynamic> json) =>
      LeaveValidationErrorModel(
        message: json['message'],
        leaveInfo: json['leave_info'] == null
            ? null
            : LeaveInfo.fromMap(json['leave_info']),
      );

  Map<String, dynamic> toMap() => {
        'message': message,
        'leave_info': leaveInfo?.toMap(),
      };
}

/// Model untuk informasi cuti yang sedang aktif
class LeaveInfo {
  final int? id;
  final String? leaveType;
  final String? startDate;
  final String? endDate;
  final String? reason;

  LeaveInfo({
    this.id,
    this.leaveType,
    this.startDate,
    this.endDate,
    this.reason,
  });

  factory LeaveInfo.fromJson(String str) => LeaveInfo.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory LeaveInfo.fromMap(Map<String, dynamic> json) => LeaveInfo(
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
