import 'package:alertzone/service/address_search_service.dart';
import 'package:alertzone/theme/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class OcurrenceCard extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> item;

  const OcurrenceCard({super.key, required this.docId, required this.item});

  @override
  State<OcurrenceCard> createState() => _OcurrenceCardState();
}

class _OcurrenceCardState extends State<OcurrenceCard> {
  bool _isExpanded = false;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Map<String, dynamic> get _details =>
      (widget.item['occurrenceDetails'] as Map<String, dynamic>?) ?? {};

  String get _geometryType =>
      AddressSearchService.resolveGeometryType(widget.item);

  String _formatDateTime() {
    final raw = _details['fullDateTime'];
    if (raw is Timestamp) {
      final DateTime dateTime = raw.toDate();
      final date = DateFormat('dd/MM/yyyy').format(dateTime);
      final time = DateFormat('HH:mm').format(dateTime);
      return '$date às $time';
    }
    return 'Data indisponível';
  }

  Widget _buildGeometryChip() {
    if (_geometryType == 'polygon') {
      return _infoChip(
        label: 'Área (Polígono)',
        icon: Icons.pentagon_outlined,
        color: Colors.redAccent,
      );
    }
    if (_geometryType == 'bus_route') {
      final direction =
          (widget.item['busDirection'] ?? 'outbound') == 'return'
              ? 'Volta'
              : 'Ida';
      return _infoChip(
        label: 'Linha de ônibus ($direction)',
        icon: Icons.directions_bus_outlined,
        color: direction == 'Volta' ? Colors.deepOrange : Colors.blue,
      );
    }
    return _infoChip(
      label: 'Ponto',
      icon: Icons.place_outlined,
      color: AppColors.primary500,
    );
  }

  Widget _infoChip({
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _onEditTapped() {
    context.goNamed('form',
      queryParameters: {'mode': 'edit'},
      extra: {
      'docIdToEdit': widget.docId,
      'initialData': widget.item,
    });
  }

  Future<void> _onDeleteTapped() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Exclusão'),
        content: const Text('Tem certeza que deseja apagar esta ocorrência?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Apagar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('map_markers').doc(widget.docId).delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ocorrência apagada com sucesso!')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao apagar ocorrência.')),
        );
      }
    }
  }

  Widget _buildBOPill(bool comBO) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: comBO ? Colors.green.shade600 : Colors.red.shade600,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        comBO ? 'SIM' : 'NÃO',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          child: Card(
            margin: const EdgeInsets.only(bottom: 0),
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(10),
                  topRight: const Radius.circular(10),
                  bottomLeft: Radius.circular(_isExpanded ? 0 : 10),
                  bottomRight: Radius.circular(_isExpanded ? 0 : 10),
                )),
            child: Padding(
              padding: const EdgeInsets.all(15.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Data/horário: ${_formatDateTime()}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Row(
                        children: [
                          const Text('Com B.O?', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 5),
                          _buildBOPill(_details['hasBo'] ?? false),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 15),

                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: _buildGeometryChip(),
                  ),

                  if (_details['occurredBus'] == true || _geometryType == 'bus_route')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4.0),
                      child: Text(
                        'Linha/Ônibus: ${widget.item['busLine'] ?? _details['busLine'] ?? 'N/A'}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),

                  Text('Endereço: ${widget.item['addressFull'] ?? 'N/A'}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Descrição: ${_details['description'] ?? 'N/A'}'),
                ],
              ),
            ),
          ),
        ),

        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Container(
            height: _isExpanded ? 55 : 0,
            margin: const EdgeInsets.only(bottom: 15),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _onEditTapped,
                    icon: Icon(Icons.edit, color: _isExpanded ? Colors.white : Colors.transparent),
                    label: const Text('EDITAR', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary500,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(10)),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 40, color: Colors.grey.shade300),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _onDeleteTapped,
                    icon: Icon(Icons.delete, color: _isExpanded ? Colors.white : Colors.transparent),
                    label: const Text('APAGAR', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.only(bottomRight: Radius.circular(10)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}