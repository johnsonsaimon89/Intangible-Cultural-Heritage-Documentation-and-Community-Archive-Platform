import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/firebase_providers.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/public_profile_screen.dart';
import '../../features/search/presentation/public_archive_screen.dart';
import '../../features/uploads/presentation/my_uploads_screen.dart';
import '../../features/uploads/presentation/upload_content_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../widgets/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  ref.watch(authStateProvider);
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isSignedIn = FirebaseAuth.instance.currentUser != null;
      final isAuthRoute = state.matchedLocation == '/auth';
      final isPublicRoute = state.matchedLocation == '/' || state.matchedLocation == '/archive';
      final isSplashRoute = state.matchedLocation == '/splash';
      
      if (isSplashRoute) return null;
      
      if (!isSignedIn && !isAuthRoute && !isPublicRoute) return '/auth';
      if (isSignedIn && isAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/upload',
            builder: (context, state) => const UploadContentScreen(),
          ),
          GoRoute(
            path: '/my-uploads',
            builder: (context, state) => const MyUploadsScreen(),
          ),
          GoRoute(
            path: '/archive',
            builder: (context, state) => const PublicArchiveScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/edit-profile',
            builder: (context, state) => const EditProfileScreen(),
          ),
          GoRoute(
            path: '/user/:id',
            builder: (context, state) => PublicProfileScreen(userId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
        ],
      ),
    ],
  );
});
