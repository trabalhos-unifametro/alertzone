import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../service/auth_service.dart';
import '../theme/app_colors.dart';
import 'theme_selector.dart';

class RightSidebarDrawer extends StatelessWidget {
  const RightSidebarDrawer({super.key});

  void _navigateTo(BuildContext context, String routeName) {
    Navigator.of(context).pop();
    GoRouter.of(context).goNamed(routeName);
  }

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();
    final colorScheme = Theme.of(context).colorScheme;
    final double bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Drawer(
      child: SafeArea(
        top: false,
        bottom: true,
        child: StreamBuilder<User?>(
          stream: authService.authStateChanges(),
          builder: (context, snapshot) {
            final User? user = snapshot.data;
            final bool isAnonymous = user == null || user.isAnonymous;
            final String userName = isAnonymous
                ? 'Visitante'
                : (user.displayName?.trim().isNotEmpty == true
                    ? user.displayName!
                    : 'Usuário');
            final String? photoUrl = isAnonymous ? null : user.photoURL;

            return Column(
              children: <Widget>[
                DrawerHeader(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primary500,
                        child: photoUrl != null
                            ? ClipOval(
                                child: Image.network(
                                  photoUrl,
                                  fit: BoxFit.cover,
                                  width: 56,
                                  height: 56,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.person,
                                      size: 36,
                                      color: Colors.white,
                                    );
                                  },
                                ),
                              )
                            : Icon(
                                isAnonymous
                                    ? Icons.person_outline
                                    : Icons.person,
                                size: 36,
                                color: Colors.white,
                              ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Olá, ',
                            style: TextStyle(
                              fontWeight: FontWeight.normal,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              '$userName!',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isAnonymous
                            ? 'Sessão anônima (exporte seus dados)'
                            : (user.email ?? ''),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.playlist_add,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Registrar ocorrência'),
                  onTap: () => _navigateTo(context, 'form'),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: Icon(
                    Icons.list_alt,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Minhas ocorrências'),
                  onTap: () => _navigateTo(context, 'occurrences'),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: Icon(
                    Icons.manage_accounts_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Meus dados / Exportar'),
                  onTap: () => _navigateTo(context, 'account'),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Política de Privacidade'),
                  onTap: () {
                    Navigator.of(context).pop();
                    GoRouter.of(context).pushNamed('privacy');
                  },
                ),
                const Divider(height: 0),
                ListTile(
                  leading: Icon(
                    Icons.description_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Termos de Uso'),
                  onTap: () {
                    Navigator.of(context).pop();
                    GoRouter.of(context).pushNamed('terms');
                  },
                ),
                const Divider(height: 0),
                const ThemeSelectorCard(compact: true),
                const Spacer(),
                if (isAnonymous)
                  ListTile(
                    leading: Icon(Icons.login, color: colorScheme.primary),
                    title: Text(
                      'Entrar ou Criar conta',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _navigateTo(context, 'login'),
                  )
                else
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title:
                        const Text('Sair', style: TextStyle(color: Colors.red)),
                    onTap: () async {
                      await authService.signOut();
                      if (context.mounted) {
                        GoRouter.of(context).goNamed('login');
                      }
                    },
                  ),
                SizedBox(height: 12 + bottomInset),
              ],
            );
          },
        ),
      ),
    );
  }
}
