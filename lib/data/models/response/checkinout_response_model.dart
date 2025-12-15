import 'dart:convert';

class CheckInOutResponseModel {
  final String? message;
  final Attendance? attendance;

  CheckInOutResponseModel({
    this.message,
    this.attendance,
  });

  factory CheckInOutResponseModel.fromJson(String str) =>
      CheckInOutResponseModel.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory CheckInOutResponseModel.fromMap(Map<String, dynamic> json) {
    try {
      return CheckInOutResponseModel(
        message: json["message"]?.toString(),
        attendance: json["attendance"] == null
            ? null
            : Attendance.fromMap(json["attendance"] as Map<String, dynamic>),
      );
    } catch (e) {
      // Fallback with just message if attendance parsing fails
      return CheckInOutResponseModel(
        message: json["message"]?.toString() ?? "Success",
        attendance: null,
      );
    }
  }

  Map<String, dynamic> toMap() => {
        "message": message,
        "attendance": attendance?.toMap(),
      };
}

class Attendance {
  final int? userId;
  final DateTime? date;
  final String? timeIn;
  final String? timeOut; // Added timeOut for checkout
  final String? latlonIn;
  final String? latlonOut; // Added latlonOut for checkout
  final DateTime? updatedAt;
  final DateTime? createdAt;
  final int? id;

  Attendance({
    this.userId,
    this.date,
    this.timeIn,
    this.timeOut,
    this.latlonIn,
    this.latlonOut,
    this.updatedAt,
    this.createdAt,
    this.id,
  });

  factory Attendance.fromJson(String str) =>
      Attendance.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Attendance.fromMap(Map<String, dynamic> json) {
    try {
      return Attendance(
        userId: json["user_id"] is int
            ? json["user_id"]
            : int.tryParse(json["user_id"].toString()),
        date: json["date"] == null
            ? null
            : DateTime.tryParse(json["date"].toString()),
        timeIn: json["time_in"]?.toString(),
        timeOut: json["time_out"]?.toString(), // Handle timeOut for checkout
        latlonIn: json["latlon_in"]?.toString(),
        latlonOut:
            json["latlon_out"]?.toString(), // Handle latlonOut for checkout
        updatedAt: json["updated_at"] == null
            ? null
            : DateTime.tryParse(json["updated_at"].toString()),
        createdAt: json["created_at"] == null
            ? null
            : DateTime.tryParse(json["created_at"].toString()),
        id: json["id"] is int
            ? json["id"]
            : int.tryParse(json["id"].toString()),
      );
    } catch (e) {
      // Return a minimal attendance object if parsing fails
      return Attendance(
        userId: null,
        date: null,
        timeIn: null,
        timeOut: null,
        latlonIn: null,
        latlonOut: null,
        updatedAt: null,
        createdAt: null,
        id: null,
      );
    }
  }

  Map<String, dynamic> toMap() => {
        "user_id": userId,
        "date": date != null
            ? "${date!.year.toString().padLeft(4, '0')}-${date!.month.toString().padLeft(2, '0')}-${date!.day.toString().padLeft(2, '0')}"
            : null,
        "time_in": timeIn,
        "time_out": timeOut, // Include timeOut
        "latlon_in": latlonIn,
        "latlon_out": latlonOut, // Include latlonOut
        "updated_at": updatedAt?.toIso8601String(),
        "created_at": createdAt?.toIso8601String(),
        "id": id,
      };
}
