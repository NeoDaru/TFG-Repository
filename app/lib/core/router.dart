import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../views/account/account_page.dart';
import '../views/account/home_page.dart';
import '../views/auth/login_page.dart';
import '../views/auth/register_page.dart';
import '../views/excursions/create_excursion_page.dart';
import '../views/excursions/excursion_detail_page.dart';
import '../views/excursions/join_excursion_page.dart';
import '../models/excursion.dart';
import '../views/excursions/edit_excursion_page.dart';
import '../models/meeting_point.dart';
import '../views/meeting_points/meeting_point_form_page.dart';
import '../views/schedules/schedule_form_page.dart';
import '../views/groups/group_form_page.dart';
import 'supabase_client.dart';

class _AuthNotifier extends ChangeNotifier {
  _AuthNotifier() {
    _subscription =
        supabase.auth.onAuthStateChange.listen((_) => notifyListeners());
  }
  late final StreamSubscription _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final appRouter = GoRouter(
  initialLocation: '/login',
  refreshListenable: _AuthNotifier(),
  redirect: (context, state) {
    final hasSession = supabase.auth.currentSession != null;
    final location = state.matchedLocation;
    final inAuthPages = location == '/login' || location == '/register';

    if (!hasSession && !inAuthPages) return '/login';
    if (hasSession && inAuthPages) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
    GoRoute(path: '/home', builder: (_, _) => const HomePage()),
    GoRoute(path: '/account', builder: (_, _) => const AccountPage()),
    GoRoute(path: '/excursions/new', builder: (_, _) => const CreateExcursionPage()),
    GoRoute(path: '/excursions/join', builder: (_, _) => const JoinExcursionPage()),
    GoRoute(path: '/excursions/:id', builder: (_, state) => ExcursionDetailPage(excursionId: state.pathParameters['id']!)),
    GoRoute(path: '/excursions/:id/edit', redirect: (_, state) => state.extra is Excursion ? null : '/excursions/${state.pathParameters['id']}',
      builder: (_, state) => EditExcursionPage(excursion: state.extra as Excursion)),
    GoRoute(path: '/excursions/:id/meeting-points/new', builder: (_, state) => MeetingPointFormPage(excursionId: state.pathParameters['id']!)),
    GoRoute(path: '/excursions/:id/meeting-points/:pointId/edit', redirect: (_, state) => state.extra is MeetingPoint ? null : '/excursions/${state.pathParameters['id']}',
      builder: (_, state) => MeetingPointFormPage(excursionId: state.pathParameters['id']!, point: state.extra as MeetingPoint)),
    GoRoute(path: '/excursions/:id/schedules/new', redirect: (_, state) => state.extra is ScheduleFormArgs ? null : '/excursions/${state.pathParameters['id']}',
      builder: (_, state) => ScheduleFormPage(args: state.extra as ScheduleFormArgs)),
    GoRoute(path: '/excursions/:id/schedules/:scheduleId/edit', redirect: (_, state) {final args = state.extra; return args is ScheduleFormArgs && args.schedule != null ? null : '/excursions/${state.pathParameters['id']}';},
      builder: (_, state) => ScheduleFormPage(args: state.extra as ScheduleFormArgs)),
    GoRoute(path: '/excursions/:id/groups/new', redirect: (_, state) => state.extra is GroupFormArgs ? null : '/excursions/${state.pathParameters['id']}',
      builder: (_, state) => GroupFormPage(excursionId: state.pathParameters['id']!, args: state.extra as GroupFormArgs)),
  ],
);