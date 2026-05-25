import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/emergency/presentation/sos_screen.dart';
import '../features/map/presentation/map_screen.dart';
import '../features/messaging/presentation/chat_screen.dart';
import '../features/messaging/presentation/conversations_screen.dart';
import '../features/mesh/presentation/identity_screen.dart';
import '../features/mesh/presentation/mesh_status_screen.dart';
import '../features/mesh/presentation/onboarding_screen.dart';
import '../features/mesh/presentation/settings_screen.dart';
import '../features/mesh/presentation/scan_screen.dart';
import '../features/topology/presentation/topology_screen.dart';
import 'shell.dart';

final appRouter = GoRouter(
  initialLocation: '/mesh',
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (_, __) => const OnboardingScreen(),
    ),
    ShellRoute(
      builder: (ctx, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/mesh', builder: (_, __) => const MeshStatusScreen()),
        GoRoute(
            path: '/conversations',
            builder: (_, __) => const ConversationsScreen()),
        GoRoute(path: '/sos', builder: (_, __) => const SosScreen()),
        GoRoute(
            path: '/topology',
            builder: (_, __) => const TopologyScreen()),
      ],
    ),
    GoRoute(
      path: '/chat/:conversationId',
      builder: (ctx, state) =>
          ChatScreen(conversationId: state.pathParameters['conversationId']!),
    ),
    GoRoute(path: '/identity', builder: (_, __) => const IdentityScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/map', builder: (_, __) => const MapScreen()),
    GoRoute(path: '/scan', builder: (_, __) => const ScanScreen()),
  ],
);
