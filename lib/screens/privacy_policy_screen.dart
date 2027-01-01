import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_colors.dart';

const String _privacyAppBaseUrl = String.fromEnvironment(
  'APP_BASE_URL',
  defaultValue: 'https://alertzone.rafaelleonan.com.br',
);

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  Future<void> _openDocument(BuildContext context, String path) async {
    final normalizedBase = _privacyAppBaseUrl.endsWith('/')
        ? _privacyAppBaseUrl.substring(0, _privacyAppBaseUrl.length - 1)
        : _privacyAppBaseUrl;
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
      title: 'AlertZone — Política de Privacidade',
      color: AppColors.primary500,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Política de Privacidade'),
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
                        Text(
                          'AlertZone — Mapa Colaborativo de Segurança',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'O AlertZone é uma plataforma colaborativa para visualizar e registrar ocorrências de segurança urbana, áreas de risco demarcadas por polígono e incidentes em linhas de ônibus.',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(context, '1. Dados coletados'),
                        const Text(
                          '• Autenticação: acesso com Google, e-mail e senha ou modo anônimo (visitante). Quando autenticado, armazenamos apenas nome, e-mail e foto opcional.\n'
                          '• Ocorrências: descrição, data/hora, existência de B.O., endereço e geometria (ponto, polígono ou linha de ônibus).\n'
                          '• Localização: utilizada apenas com sua permissão para centralizar o mapa.',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(
                          context,
                          '2. Usuários anônimos, exportação e exclusão',
                        ),
                        const Text(
                          '• Usuários anônimos também podem registrar e gerenciar suas ocorrências.\n'
                          '• Qualquer usuário pode exportar seus dados em formato JSON na tela "Meus dados" para não perder registros.\n'
                          '• Qualquer usuário pode excluir permanentemente sua conta e remover todas as suas ocorrências e dados diretamente em "Meus dados".',
                        ),
                        const SizedBox(height: 18),
                        _sectionTitle(context, '3. Privacidade e segurança'),
                        const Text(
                          'Seus dados privados (e-mail, telefone e contato) nunca são exibidos publicamente no mapa nem compartilhados com terceiros para fins comerciais.',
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
                              onPressed: () => _openDocument(
                                context,
                                'politica-e-privacidade.pdf',
                              ),
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              label: const Text('Política em PDF'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _openDocument(
                                context,
                                'termos-de-servico.pdf',
                              ),
                              icon: const Icon(Icons.description_outlined),
                              label: const Text('Termos de Serviço (PDF)'),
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
