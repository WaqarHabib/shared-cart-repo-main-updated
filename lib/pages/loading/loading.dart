import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/features/restaurants/presentation/pages/restaurants.dart';
import 'package:jidlopodnos/shared/models/user_model.dart';
import 'package:jidlopodnos/shared/models/address_model.dart';
import 'package:jidlopodnos/pages/home/home.dart';
import 'package:jidlopodnos/pages/introScreen/intro_screen.dart';
import 'package:jidlopodnos/features/auth/presentation/pages/auth_page.dart';
import 'package:jidlopodnos/features/auth/enums/auth_enums.dart';
import 'package:jidlopodnos/shared/providers/addresses_provider.dart';
import 'package:jidlopodnos/shared/services/auth_service.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/core/navigation/deep_links/deep_links_handler.dart';
import 'package:jidlopodnos/shared/services/notifications_service.dart';
import 'package:jidlopodnos/shared/services/fcm_service.dart';
import 'package:jidlopodnos/core/services/app_launch_state.dart';
import 'package:jidlopodnos/core/services/notification_queue.dart';
import 'package:jidlopodnos/core/widgets/modals/vop_gdpr_consent_bottom_sheet.dart';
import 'package:jidlopodnos/core/utils/logger.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:jidlopodnos/firebase_options.dart';
import 'package:jidlopodnos/core/services/app_rating_manager.dart';
import 'package:jidlopodnos/core/services/analytics_service.dart';
import 'package:jidlopodnos/core/services/connectivity_service.dart';
import 'package:jidlopodnos/core/widgets/modals/connection_error_bottom_sheet.dart';
import 'package:jidlopodnos/shared/services/version_check_service.dart';
import 'package:jidlopodnos/pages/app_update/app_update_page.dart';
import 'package:package_info_plus/package_info_plus.dart';

class LoadingPage extends StatefulWidget {
  const LoadingPage({super.key});

  @override
  State<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends State<LoadingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  static const String _tag = 'LoadingPage';

  @override
  void initState() {
    super.initState();
    Logger.d(_tag, 'Initializing LoadingPage');

    try {
      // Preserve the native splash screen until we're ready to remove it
      FlutterNativeSplash.preserve(
          widgetsBinding: WidgetsFlutterBinding.ensureInitialized());

      // Initialize the animation controller
      _controller = AnimationController(vsync: this);
      _controller.addStatusListener((status) {
        if (status == AnimationStatus.forward) {
          // Small delay to ensure smooth transition from splash screen
          Future.delayed(const Duration(milliseconds: 100), () {
            FlutterNativeSplash.remove();
          });
        }
      });

      _initializeApp();
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error during LoadingPage initialization', e, stackTrace);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Check internet connectivity at app startup and show modal if no connection
  Future<void> _checkConnectivityAtStartup() async {
    try {
      Logger.d(_tag, 'Checking connectivity at startup');

      // Check if we have internet connection
      final hasConnection = await ConnectivityService.checkConnectivity();

      if (!hasConnection) {
        Logger.i(_tag,
            'No internet connection at startup, showing connection modal');

        if (mounted) {
          // Show connection error modal and wait for connection
          await showConnectionErrorBottomSheet(
            context: context,
            onRetry: () async {
              Logger.d(_tag, 'Retry triggered from startup connectivity check');

              // Check connectivity again
              final retryConnection =
                  await ConnectivityService.checkConnectivity();

              if (retryConnection) {
                Logger.i(_tag, 'Connection restored at startup, closing modal');
                if (mounted) {
                  Navigator.of(context).pop();
                }
              } else {
                Logger.w(_tag, 'Still no connection after retry at startup');
                // Modal will stay open for user to try again
              }
            },
          );
        }
      } else {
        Logger.d(_tag, 'Internet connection available at startup');
      }
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error checking connectivity at startup', e, stackTrace);
      // Continue with app initialization even if connectivity check fails
    }
  }

  Future<void> _initializeApp() async {
    try {
      Logger.d(_tag, 'Starting app initialization');

      // Check internet connectivity FIRST before any API calls
      await _checkConnectivityAtStartup();

      // Initialize Firebase first (required for other services)
      await _initializeFirebase();

      // Initialize core services in parallel where possible
      final results = await Future.wait([
        _initializeDeviceInfo(),
        _initializeSystemSettings(),
        SharedPreferences.getInstance(),
      ]);

      final isSimulator = results[0] as bool;
      final prefs = results[2] as SharedPreferences;

      // Initialize notifications
      await _initializeNotifications(isSimulator);

      // Check app version before proceeding
      final shouldShowUpdate = await _checkAppVersion();
      if (shouldShowUpdate) return;

      // Check first launch
      final isFirstLaunch = await _handleFirstLaunch(prefs);
      if (isFirstLaunch) return;

      // Initialize app state and routing
      await _initializeAppState();
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Critical error during app initialization', e, stackTrace);
      // Fallback to auth page on critical error
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthPage()),
        );
      }
    }
  }

  Future<void> _initializeFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        Logger.d(_tag, 'Initializing Firebase');
        await Firebase.initializeApp(
          name: "jidlopodnos",
          options: DefaultFirebaseOptions.currentPlatform,
        );
        Logger.d(_tag, 'Firebase initialized successfully');
      }

      // Initialize Firebase Analytics after Firebase Core
      Logger.d(_tag, 'Initializing Firebase Analytics');
      await AnalyticsService.initialize();
      Logger.d(_tag, 'Firebase Analytics initialized successfully');
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Failed to initialize Firebase', e, stackTrace);
      rethrow;
    }
  }

  Future<bool> _initializeDeviceInfo() async {
    try {
      Logger.d(_tag, 'Checking device info');
      final deviceInfo = DeviceInfoPlugin();
      bool isSimulator = false;

      if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        isSimulator = !iosInfo.isPhysicalDevice;
        Logger.d(_tag, 'iOS device detected, isSimulator: $isSimulator');
      } else {
        Logger.d(_tag, 'Non-iOS device detected');
      }

      return isSimulator;
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Failed to get device info', e, stackTrace);
      return false; // Assume physical device on error
    }
  }

  Future<void> _initializeSystemSettings() async {
    try {
      Logger.d(_tag, 'Setting system UI preferences');
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
      );
    } catch (e) {
      Logger.w(_tag, 'Failed to set system UI preferences: $e');
      // Non-critical error, continue execution
    }
  }

  Future<void> _initializeNotifications(bool isSimulator) async {
    try {
      Logger.d(_tag, 'Initializing local notification service');
      await NotificationService().init();

      if (isSimulator) {
        Logger.d(_tag, 'Running on simulator - showing test notification');
        NotificationService().showNotification(
          id: 1,
          title: 'Lokální test',
          body: 'Běžíš na simulátoru, FCM je přeskočeno.',
        );
      } else {
        Logger.d(
            _tag, 'Physical device - initializing FCM for all notifications');
        // Initialize FCM immediately for physical devices to handle all notification types
        try {
          final fcmInitialized = await FCMService.ensureInitialized();
          if (fcmInitialized) {
            Logger.d(_tag, 'FCM initialized successfully in loading phase');
          } else {
            Logger.w(_tag, 'FCM initialization failed in loading phase');
          }
        } catch (e, stackTrace) {
          Logger.e(
              _tag, 'Error initializing FCM in loading phase', e, stackTrace);
        }
      }
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Failed to initialize notifications', e, stackTrace);
      // Non-critical error, continue execution
    }
  }

  Future<bool> _handleFirstLaunch(SharedPreferences prefs) async {
    try {
      final isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;

      if (isFirstLaunch) {
        Logger.d(_tag, 'First launch detected');
        await prefs.setBool('isFirstLaunch', false);

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (introContext) => IntroScreen(
                onDone: () {
                  Navigator.pushReplacement(
                    introContext,
                    MaterialPageRoute(builder: (_) => const AuthPage()),
                  );
                },
              ),
            ),
          );
          return true;
        }
      }

      return false;
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error handling first launch', e, stackTrace);
      return false;
    }
  }

  Future<void> _initializeAppState() async {
    if (!mounted) return;

    try {
      Logger.d(_tag, 'Initializing app state');

      final authService = Provider.of<AuthService>(context, listen: false);
      final userModel = Provider.of<UserModel>(context, listen: false);
      final addressProvider =
          Provider.of<AddressProvider>(context, listen: false);
  final cartProvider = Provider.of<CartProvider>(context, listen: false);
      Logger.d(_tag, 'About to initialize deep link handler');

      // Initialize deep link handler early with timeout and error handling
      try {
        final deepLinkHandler = DeepLinkHandler.instance;
        await deepLinkHandler.init().timeout(const Duration(seconds: 5));
        Logger.d(_tag, 'Deep link handler initialized successfully');
      } catch (e, stackTrace) {
        Logger.e(_tag, 'Failed to initialize deep link handler', e, stackTrace);
        // Continue without deep link handler if it fails
      }

      Logger.d(_tag, 'Starting parallel initialization tasks');

      // Run initialization tasks individually with timeouts to identify problematic task
      try {
        Logger.d(_tag, 'Starting delay task');
        await Future.delayed(const Duration(seconds: 1));
        Logger.d(_tag, 'Delay task completed');

        Logger.d(_tag, 'Starting session restore');
        try {
          await authService
              .restoreSession(userModel)
              .timeout(const Duration(seconds: 10));
          Logger.d(_tag, 'Session restore completed');
        } catch (e) {
          Logger.e(_tag, 'Session restore failed: $e');
        }

        Logger.d(_tag, 'Starting cart loading');
        try {
          await cartProvider
              .loadCartFromStorage()
              .timeout(const Duration(seconds: 10));
          Logger.d(_tag, 'Cart loading completed');
        } catch (e) {
          Logger.e(_tag, 'Cart loading failed: $e');
        }

        Logger.d(_tag, 'All initialization tasks completed');
      } catch (e, stackTrace) {
        Logger.e(_tag, 'Error in initialization tasks', e, stackTrace);
        // Continue even if some tasks fail
      }

      // Refresh user data from API after restoring session
      Logger.d(_tag, 'About to refresh user data from API');
      try {
        await authService
            .refreshUserFromApi(userModel)
            .timeout(const Duration(seconds: 10));
        Logger.d(_tag, 'User data refreshed from API successfully');
      } catch (e, stackTrace) {
        Logger.e(_tag, 'Error refreshing user data from API', e, stackTrace);
        // Continue even if API refresh fails
      }

      // Handle VOP/GDPR consent and routing
      Logger.d(_tag, 'About to handle user state and routing');
      await _handleUserStateAndRouting(authService, userModel, addressProvider);
      Logger.d(_tag, 'User state and routing completed');
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error initializing app state', e, stackTrace);
      // Fallback to auth page
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthPage()),
        );
      }
    }
  }

  Future<void> _handleUserStateAndRouting(AuthService authService,
      UserModel userModel, AddressProvider addressProvider) async {
    if (!mounted) return;

    try {
      final isLoggedIn = await authService.isLoggedIn();
      Logger.d(_tag,
          'User state - isLoggedIn: $isLoggedIn, isGuest: ${userModel.isGuest}');
      Logger.d(_tag,
          'User consents - VOP: ${userModel.vop}, GDPR: ${userModel.gdpr}');

      // Check VOP/GDPR consent
      if (isLoggedIn &&
          !userModel.isGuest &&
          (userModel.vop != true || userModel.gdpr != true)) {
        Logger.d(_tag, 'Showing VOP/GDPR consent modal');
        await _showVopGdprConsentModal(userModel);
        if (!mounted) return;
        Logger.d(_tag, 'VOP/GDPR modal closed');
      }

      // Check and set last address
      await _checkAndSetLastAddress(userModel, addressProvider);

      // Route based on user state (skip if launched from external source)
      if (!AppLaunchState().isLaunchedFromExternalSource) {
        await _routeBasedOnUserState(isLoggedIn, userModel);
      } else {
        Logger.d(_tag,
            'Skipping routing - launched from external source, let handlers manage navigation');
      }

      // Mark app as ready for deep link processing and notification handling
      // with small delay to ensure navigation is fully completed
      Future.delayed(const Duration(milliseconds: 500), () {
        DeepLinkHandler.instance.setAppReady(true);
        NotificationQueue().setAppReady(true);
        Logger.d(_tag, 'App marked as ready for notifications and deep links');
      });
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error handling user state and routing', e, stackTrace);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthPage()),
        );
      }
    }
  }

  Future<void> _routeBasedOnUserState(
      bool isLoggedIn, UserModel userModel) async {
    if (!mounted) return;

    try {
      // Guest user - go to Home
      if (userModel.isGuest) {
        Logger.d(_tag, 'Routing guest user to Home');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Home()),
        );
        return;
      }

      if (isLoggedIn) {
        // User scheduled for deletion - account recovery
        if (userModel.deleteDate != null) {
          Logger.d(_tag, 'Routing user to account recovery');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const AuthPage(initialFlow: AuthFlow.accountRecovery),
            ),
          );
          return;
        }

        // Verified user - go to Home
        if (userModel.phoneVerified != false) {
          Logger.d(_tag, 'Routing verified user to Home');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const Home()),
          );

          // Show rating modal after app launch
          Future.delayed(const Duration(seconds: 3), () {
            if (mounted) {
              AppRatingManager.onAppLaunch(context);
            }
          });

          return;
        } else {
          // Unverified user - phone verification needed
          Logger.d(
              _tag, 'Routing unverified user to login for phone verification');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const AuthPage(initialFlow: AuthFlow.login),
            ),
          );
          return;
        }
      } else {
        // Not logged in - go to auth
        Logger.d(_tag, 'Routing unauthenticated user to auth');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthPage()),
        );
      }
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error during routing', e, stackTrace);
      // Fallback routing
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthPage()),
        );
      }
    }
  }

  // Show VOP/GDPR consent modal
  Future<void> _showVopGdprConsentModal(UserModel userModel) async {
    try {
      await showVopGdprConsentBottomSheet(
        context: context,
        userModel: userModel,
      );
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error showing VOP/GDPR consent modal', e, stackTrace);
    }
  }

  /// Check app version and show update page if needed
  Future<bool> _checkAppVersion() async {
    try {
      Logger.d(_tag, 'Checking app version');

      // Call version check service
      final versionInfo = await VersionCheckService.checkVersion();

      if (versionInfo == null) {
        Logger.w(_tag, 'Version check failed, continuing with app launch');
        return false; // Continue with normal app flow
      }

      Logger.i(_tag, 'Version check result: ${versionInfo.toString()}');

      // If force update is required, show update page
      if (versionInfo.forceUpdate) {
        Logger.i(_tag, 'Force update required, showing update page');

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  AppUpdatePage(versionInfo: versionInfo, onContinue: null),
            ),
          );
          return true;
        }
      } else {
        // Optional update - check if current version is outdated
        try {
          final packageInfo = await PackageInfo.fromPlatform();
          final currentVersion = packageInfo.version;

          final isOutdated = VersionCheckService.isVersionOutdated(
              currentVersion, versionInfo.version);

          if (isOutdated) {
            if (mounted) {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => AppUpdatePage(
                    versionInfo: versionInfo,
                    onContinue: () async {
                      Logger.d(
                          _tag, 'User chose to continue, closing update page');
                      Navigator.of(context)
                          .pop(true); // Return true to continue
                    },
                  ),
                ),
              );
              result == true;
            }
          } else {
            Logger.d(_tag, 'App version is up to date, continuing normally');
          }
        } catch (e, stackTrace) {
          Logger.e(_tag, 'Error checking package info for version comparison',
              e, stackTrace);
          // Continue with normal flow if version comparison fails
        }
      }

      return false; // Continue with normal app flow
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error during version check', e, stackTrace);
      return false;
    }
  }

  // Check and set the user's last address
  Future<void> _checkAndSetLastAddress(
      UserModel userModel, AddressProvider addressProvider) async {
    try {
      Logger.d(_tag, 'Checking user last address');

      final authService = Provider.of<AuthService>(context, listen: false);
      final userData = await authService.getUserData();

      if (userData != null && userData.containsKey('last_address')) {
        final lastAddress = userData['last_address'];
        if (lastAddress != null) {
          Logger.d(_tag, 'Found last address, setting as active');

          final address = Address(
            id: DateTime.now().millisecondsSinceEpoch,
            name: '',
            address: lastAddress['address'] ?? '',
            gpsX: lastAddress['gps_x'] ?? 0.0,
            gpsY: lastAddress['gps_y'] ?? 0.0,
            note1: '',
            note2: '',
          );

          await addressProvider.setAddress(address);

          // Check if we should skip navigation (notification or deep link launch)
          final shouldSkipNavigation =
              AppLaunchState().isLaunchedFromExternalSource;

          if (shouldSkipNavigation) {
            Logger.d(_tag,
                'Skipping last_address navigation - launched from notification or deep link');
            return;
          }

          // Navigate to restaurants if conditions are met (normal app launch)
          if (mounted &&
              userModel.phoneVerified != false &&
              userModel.deleteDate == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                Logger.d(_tag, 'Address saved, navigating to restaurants');
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const Restaurants(),
                    settings:
                        const RouteSettings(name: 'restaurants_from_home'),
                  ),
                );
              }
            });
          }
        }
      }
    } catch (e, stackTrace) {
      Logger.e(_tag, 'Error checking last address', e, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 125,
              child: Lottie.asset(
                "assets/lotties/logo_animace_white_cut.json",
                height: 300,
                width: 300,
                repeat: false,
                fit: BoxFit.contain,
                controller: _controller,
                onLoaded: (composition) {
                  _controller.duration = composition.duration;
                  _controller.forward();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
