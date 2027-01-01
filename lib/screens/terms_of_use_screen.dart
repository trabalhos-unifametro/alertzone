import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_colors.dart';

const String _termsAppBaseUrl = String.fromEnvironment(
  'APP_BASE_URL',
  defaultValue: 'https://alertzone.rafaelleonan.com.br',
);

class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  Future<void> _openDocument(BuildContext context, String path) async {
    final normalizedBase = _termsAppBaseUrl.endsWith('/')
        ? _termsAppBaseUrl.substring(0, _termsAppBaseUrl.length - 1)
        : _termsAppBaseUrl;
    final url = Uri.parse('$normalizedBase/$path');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o documento.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Title(
      title: 'AlertZone — Termos de Uso',
      color: AppColors.primary500,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Termos de Uso'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: true,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + bottomInset),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary500,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Image.asset(
                                'assets/images/splash-logo.png',
                                width: 32,
                                height: 32,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'AlertZone — Termos de Uso',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Ao utilizar o AlertZone, você concorda com as condições abaixo para uso da plataforma colaborativa de ocorrências de segurança, áreas de risco e linhas de ônibus.',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(context, '1. Finalidade informativa'),
                        const Text(
                          'O AlertZone tem caráter colaborativo e informativo. O aplicativo não substitui canais oficiais de emergência (como Polícia Militar 190 ou SAMU 192) nem o registro formal de Boletim de Ocorrência.',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(
                          context,
                          '2. Responsabilidade pelos relatos',
                        ),
                        const Text(
                          '• Cada usuário é responsável pela veracidade das ocorrências registradas.\n'
                          '• Não publique informações falsas, ofensivas ou dados pessoais sensíveis de terceiros (nome completo, telefone, CPF ou fotos sem consentimento).',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(
                          context,
                          '3. Contas, acesso anônimo e exclusão',
                        ),
                        const Text(
                          '• Usuários autenticados e anônimos podem registrar e gerenciar suas ocorrências.\n'
                          '• É possível exportar todos os seus dados em JSON ou excluir permanentemente sua conta e seus registros na tela "Meus dados".',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(
                          context,
                          '4. Disponibilidade do serviço',
                        ),
                        const Text(
                          'O serviço é disponibilizado "como está", sujeito a atualizações e melhorias contínuas, sem garantia de disponibilidade ininterrupta ou precisão absoluta dos relatos da comunidade.',
                        ),
                        const SizedBox(height: 22),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => context.go('/home'),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Ir para o Mapa'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.pushNamed('privacy'),
                              icon: const Icon(Icons.privacy_tip_outlined),
                              label: const Text('Política de Privacidade'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _openDocument(
                                context,
                                'termos-de-servico.pdf',
                              ),
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              label: const Text('Termos em PDF'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
