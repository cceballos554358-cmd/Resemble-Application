import 'package:flutter/material.dart';

class OnboardingModel {
  final int pageIndex;
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color accentColor;

  const OnboardingModel({
    required this.pageIndex,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accentColor,
  });

  static List<OnboardingModel> get defaultPages => const [
        OnboardingModel(
          pageIndex: 0,
          title: 'Welcome to Resemble',
          subtitle: 'Reveal Another Side of You',
          description:
              'Discover and rent stunning costumes for cosplay, themed parties, theatrical events, and celebrations effortlessly.',
          icon: Icons.masks_rounded,
          accentColor: Color(0xFF6C5CE7),
        ),
        OnboardingModel(
          pageIndex: 1,
          title: 'Discover Costumes',
          subtitle: 'Endless Themes & Styles',
          description:
              'Explore curated categories, search in real-time, filter by sizes, prices, and availability with intuitive uniform gallery cards.',
          icon: Icons.search_rounded,
          accentColor: Color(0xFF00CEC9),
        ),
        OnboardingModel(
          pageIndex: 2,
          title: 'Reserve Your Costume',
          subtitle: 'Transparent Rental Calculations',
          description:
              'Choose your size, quantity, pickup, and return dates. Automatic rental fee and deposit calculation with instant availability checks.',
          icon: Icons.calendar_month_rounded,
          accentColor: Color(0xFF8B5CF6),
        ),
        OnboardingModel(
          pageIndex: 3,
          title: 'Track Your Bookings',
          subtitle: 'Real-time Status Updates',
          description:
              'Stay updated every step of the way: Pending, Approved, Ready for Pickup, Active Rental, and Returned records at your fingertips.',
          icon: Icons.confirmation_number_rounded,
          accentColor: Color(0xFF10B981),
        ),
        OnboardingModel(
          pageIndex: 4,
          title: 'Stay Connected',
          subtitle: 'Direct In-app Communication',
          description:
              'Chat directly with business owners to coordinate fittings, special requests, pickups, and return inspections in real-time.',
          icon: Icons.chat_bubble_outline_rounded,
          accentColor: Color(0xFFFF7675),
        ),
      ];
}
