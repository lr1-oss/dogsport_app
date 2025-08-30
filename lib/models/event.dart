import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Event {
  final String id;
  final String title;
  final String organization;
  final String parentOrganization;
  final List<String> eligibleBreeds;
  final DateTime date;
  final String location;
  final String address;
  final String eventType;
  final String description;
  final String contactEmail;
  final double latitude;
  final double longitude;
  final bool awdfChampionshipQualifier;
  final DateTime? lastUpdated;

  Event({
    required this.id,
    required this.title,
    required this.organization,
    required this.parentOrganization,
    required this.eligibleBreeds,
    required this.date,
    required this.location,
    required this.address,
    required this.eventType,
    required this.description,
    required this.contactEmail,
    required this.latitude,
    required this.longitude,
    required this.awdfChampionshipQualifier,
    this.lastUpdated,
  });

  // Add these getters INSIDE the class
  Color get eventTypeColor {
    return Colors.blue; // Simple default color
  }

  String get formattedDate {
    return DateFormat('MMM d, yyyy').format(date);
  }

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'],
      title: json['title'],
      organization: json['organization'],
      parentOrganization: json['parentOrganization'],
      eligibleBreeds: List<String>.from(json['eligibleBreeds']),
      date: DateTime.parse(json['date']),
      location: json['location'],
      address: json['address'],
      eventType: json['eventType'],
      description: json['description'],
      contactEmail: json['contactEmail'],
      latitude: json['latitude'].toDouble(),
      longitude: json['longitude'].toDouble(),
      awdfChampionshipQualifier: json['awdfChampionshipQualifier'],
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'organization': organization,
      'parentOrganization': parentOrganization,
      'eligibleBreeds': eligibleBreeds,
      'date': date.toIso8601String(),
      'location': location,
      'address': address,
      'eventType': eventType,
      'description': description,
      'contactEmail': contactEmail,
      'latitude': latitude,
      'longitude': longitude,
      'awdfChampionshipQualifier': awdfChampionshipQualifier,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  Event copyWith({
    String? id,
    String? title,
    String? organization,
    String? parentOrganization,
    List<String>? eligibleBreeds,
    DateTime? date,
    String? location,
    String? address,
    String? eventType,
    String? description,
    String? contactEmail,
    double? latitude,
    double? longitude,
    bool? awdfChampionshipQualifier,
    DateTime? lastUpdated,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      organization: organization ?? this.organization,
      parentOrganization: parentOrganization ?? this.parentOrganization,
      eligibleBreeds: eligibleBreeds ?? this.eligibleBreeds,
      date: date ?? this.date,
      location: location ?? this.location,
      address: address ?? this.address,
      eventType: eventType ?? this.eventType,
      description: description ?? this.description,
      contactEmail: contactEmail ?? this.contactEmail,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      awdfChampionshipQualifier:
          awdfChampionshipQualifier ?? this.awdfChampionshipQualifier,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
