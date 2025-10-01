import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/core/widgets/buttons/jpn_button.dart';
import 'package:jidlopodnos/core/widgets/modals/app_feedback_question_bottom_sheet.dart';
import 'package:jidlopodnos/shared/models/user_model.dart';
import 'package:jidlopodnos/pages/Addresses/addresses_page.dart';
import 'package:jidlopodnos/pages/Home/Account/contactPage/contact_page.dart';
import 'package:jidlopodnos/pages/Home/Account/userSettingPage/user_setting_page.dart';
import 'package:jidlopodnos/pages/home/Account/accountPage/widgets/account_header.dart';
import 'package:jidlopodnos/pages/home/Account/notificationSettingsPage/notification_settings_page.dart';
import 'package:jidlopodnos/pages/home/homePage/home_page.dart';
import 'package:jidlopodnos/pages/webPageViewer/web_page_viewer.dart';
import 'package:jidlopodnos/shared/services/auth_service.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/shared/providers/order_provider.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_divider.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_icon.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_list_tile.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:provider/provider.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

Future<void> _showLogoutDialog(BuildContext context) async {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return const LogoutDialog();
    },
  );
}

Future<void> signOut(BuildContext context, AuthService authService) async {
  _showLogoutDialog(context);

  try {
    debugPrint("🔄 Začínám odhlašování...");

  final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final userModel = Provider.of<UserModel>(context, listen: false);

    debugPrint("🔄 Volám authService.logout()...");
    await authService.logout();
    debugPrint("✅ authService.logout() dokončeno");

    debugPrint("🔄 Mažu UserModel...");
    userModel.clear();
    debugPrint("✅ UserModel vymazán");

    debugPrint("🔄 Mažu košík...");
    cartProvider.clearAllCarts();
    debugPrint("✅ Košík vymazán");

    debugPrint("🔄 Mažu objednávky...");
    orderProvider.clearOrder();
    debugPrint("✅ Objednávky vymazány");

    if (context.mounted) {
      Navigator.of(context).pop();
    }

    if (context.mounted) {
      debugPrint("🔄 Navigace na /auth...");
      Navigator.of(context).pushReplacementNamed('/auth');
      debugPrint("✅ Navigace dokončena");
    } else {
      debugPrint("❌ Context není mounted, navigace přeskočena");
    }

    debugPrint("✅ Odhlášení úspěšně dokončeno");
  } catch (e, stackTrace) {
    debugPrint("❌ Chyba při odhlašování: $e");
    debugPrint("❌ Stack trace: $stackTrace");

    if (context.mounted) {
      Navigator.of(context).pop();
    }

    if (context.mounted) {
      debugPrint("🔄 Pokus o nouzovou navigaci...");
      Navigator.of(context).pushReplacementNamed('/auth');
    }
  }
}

class _AccountPageState extends State<AccountPage> {
  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserModel>(context);
    final authService = Provider.of<AuthService>(context, listen: false);
    final bool isLoggedIn = !user.isGuest;

    // Define all possible tiles
    final List<_AccountTileData> allTiles = [
      // Logged in only tiles
      if (isLoggedIn) ...[
        _AccountTileData(
          title: "Nastavení",
          icon: 'settings',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const UserSettingsPage()),
          ),
        ),
        _AccountTileData(
          title: "Notifikace",
          icon: 'notifications',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const NotificationSettingsPage()),
          ),
        ),
        _AccountTileData(
          title: "Uložené adresy",
          icon: 'my-adresses',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddressesPage()),
          ),
        ),
      ],
      // Common tiles for both logged in and logged out users
      _AccountTileData(
        title: "Kontakty",
        icon: 'support',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ContactPage()),
        ),
      ),
      _AccountTileData(
        title: "Všeobecné obchodní podmínky",
        icon: 'receipt',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const WebPageViewer(
                url: 'https://jpn.jidlopodnos.cz/voplite',
                title: 'VOP',
              ),
            ),
          );
        },
      ),
      _AccountTileData(
        title: "Ochrana osobních údajů",
        icon: 'receipt',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const WebPageViewer(
                url: 'https://jpn.jidlopodnos.cz/gdprlite',
                title: 'GDPR',
              ),
            ),
          );
        },
      ),
      _AccountTileData(
        title: "Úvod",
        icon: 'home',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) =>
                    const HomePage(showBottomNavigation: true)),
          );
        },
      ),
      // Debug only tile
      if (DebugConfig.debugMode)
        _AccountTileData(
          title: "App Rating",
          icon: 'home',
          onTap: () {
            showAppFeedbackQuestion(context);
          },
        ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header section - different for logged in vs logged out
            if (isLoggedIn)
              AccountHeaderCard(
                authService: authService,
                user: user,
              )
            else
              _buildGuestHeader(context),

            // Tiles list
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allTiles.length,
              separatorBuilder: (context, index) => const JpnDivider(
                type: JpnDividerType.thin,
                indent: 16,
                endIndent: 16,
              ),
              itemBuilder: (context, index) {
                final item = allTiles[index];
                return JpnListTile(
                  title: item.title,
                  iconName: item.icon,
                  onTap: item.onTap,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestHeader(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.yellow,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const JpnText(
                          text: 'Můj účet',
                          fontWeight: FontWeight.bold,
                        ),
                        IconButton(
                          icon: const JpnIcon(
                              name: "user", color: AppColors.blue),
                          onPressed: () {
                            Navigator.of(context).pushReplacementNamed('/auth');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    const JpnText(
                      text: 'Přihlašte se,\na získejte více výhod!',
                      type: "title1",
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: JpnButton(
                          text: "Přihlásit se",
                          type: "blueBorder",
                          onPressed: () {
                            Navigator.of(context).pushReplacementNamed('/auth');
                          }),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ],
    );
  }
}

class _AccountTileData {
  final String title;
  final String icon;
  final VoidCallback onTap;

  _AccountTileData({
    required this.title,
    required this.icon,
    required this.onTap,
  });
}

class LogoutDialog extends StatelessWidget {
  const LogoutDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.blue),
            ),
            SizedBox(height: 24),
            Text(
              'Odhlašuji...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.darkGrey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Prosím počkejte, probíhá odhlašování z účtu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
