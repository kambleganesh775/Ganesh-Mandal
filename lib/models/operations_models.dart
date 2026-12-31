import '../core/utils/formatters.dart';

class Volunteer {
  const Volunteer({
    required this.id,
    required this.seasonId,
    required this.name,
    required this.nameMr,
    required this.role,
    required this.roleMr,
    required this.phone,
  });

  final String id;
  final String seasonId;
  final String name;
  final String nameMr;
  final String role;
  final String roleMr;
  final String phone;

  String displayName({required bool isEnglish}) =>
      (!isEnglish && nameMr.isNotEmpty) ? nameMr : name;

  String displayRole({required bool isEnglish}) =>
      (!isEnglish && roleMr.isNotEmpty) ? roleMr : role;

  factory Volunteer.fromJson(Map<String, dynamic> json) => Volunteer(
        id: json['id'] as String,
        seasonId: json['season_id'] as String,
        name: (json['name'] as String?) ?? '',
        nameMr: (json['name_mr'] as String?) ?? '',
        role: (json['role'] as String?) ?? '',
        roleMr: (json['role_mr'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
      );
}

class MandalEvent {
  const MandalEvent({
    required this.id,
    required this.seasonId,
    required this.title,
    required this.titleMr,
    this.eventDate,
    required this.eventTime,
    required this.location,
    required this.locationMr,
    this.volunteerId,
  });

  final String id;
  final String seasonId;
  final String title;
  final String titleMr;
  final DateTime? eventDate;
  final String eventTime;
  final String location;
  final String locationMr;
  final String? volunteerId;

  String displayTitle({required bool isEnglish}) =>
      (!isEnglish && titleMr.isNotEmpty) ? titleMr : title;

  String displayLocation({required bool isEnglish}) =>
      (!isEnglish && locationMr.isNotEmpty) ? locationMr : location;

  factory MandalEvent.fromJson(Map<String, dynamic> json) => MandalEvent(
        id: json['id'] as String,
        seasonId: json['season_id'] as String,
        title: (json['title'] as String?) ?? '',
        titleMr: (json['title_mr'] as String?) ?? '',
        eventDate: Formatters.parseIsoDate(json['event_date'] as String?),
        eventTime: (json['event_time'] as String?) ?? '',
        location: (json['location'] as String?) ?? '',
        locationMr: (json['location_mr'] as String?) ?? '',
        volunteerId: json['volunteer_id'] as String?,
      );
}

class MandalTask {
  const MandalTask({
    required this.id,
    required this.seasonId,
    required this.title,
    required this.titleMr,
    this.dueDate,
    this.volunteerId,
    required this.status,
  });

  final String id;
  final String seasonId;
  final String title;
  final String titleMr;
  final DateTime? dueDate;
  final String? volunteerId;
  final String status; // 'open' or 'done'

  String displayTitle({required bool isEnglish}) =>
      (!isEnglish && titleMr.isNotEmpty) ? titleMr : title;

  factory MandalTask.fromJson(Map<String, dynamic> json) => MandalTask(
        id: json['id'] as String,
        seasonId: json['season_id'] as String,
        title: (json['title'] as String?) ?? '',
        titleMr: (json['title_mr'] as String?) ?? '',
        dueDate: Formatters.parseIsoDate(json['due_date'] as String?),
        volunteerId: json['volunteer_id'] as String?,
        status: (json['status'] as String?) ?? 'open',
      );
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.seasonId,
    required this.name,
    required this.nameMr,
    required this.quantity,
    required this.condition,
    required this.conditionMr,
  });

  final String id;
  final String seasonId;
  final String name;
  final String nameMr;
  final int quantity;
  final String condition;
  final String conditionMr;

  String displayName({required bool isEnglish}) =>
      (!isEnglish && nameMr.isNotEmpty) ? nameMr : name;

  String displayCondition({required bool isEnglish}) =>
      (!isEnglish && conditionMr.isNotEmpty) ? conditionMr : condition;

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
        id: json['id'] as String,
        seasonId: json['season_id'] as String,
        name: (json['name'] as String?) ?? '',
        nameMr: (json['name_mr'] as String?) ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        condition: (json['condition'] as String?) ?? '',
        conditionMr: (json['condition_mr'] as String?) ?? '',
      );
}
