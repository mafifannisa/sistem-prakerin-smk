import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/services/storage_service.dart';
import '../../data/models/journal_model.dart';
import '../cubit/journal_cubit.dart';
import '../cubit/journal_state.dart';
import 'journal_editor_page.dart';

class JournalListPage extends StatefulWidget {
  const JournalListPage({super.key});

  @override
  State<JournalListPage> createState() => _JournalListPageState();
}

class _JournalListPageState extends State<JournalListPage> {
  @override
  void initState() {
    super.initState();
    context.read<JournalCubit>().fetchJournals();
  }

  Future<void> _confirmDelete(JournalModel journal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jurnal?'),
        content: Text('Hapus jurnal tanggal ${journal.tanggal}? Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('HAPUS', style: TextStyle(color: AppTheme.crimson, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<JournalCubit>().deleteJournal(journal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jurnal Harian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<JournalCubit>().fetchJournals(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.emerald,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('TULIS JURNAL'),
        onPressed: () async {
          final cubit = context.read<JournalCubit>();
          final res = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const JournalEditorPage()),
          );
          if (res == true && mounted) {
            setState(() {});
            cubit.fetchJournals();
          }
        },
      ),
      body: BlocConsumer<JournalCubit, JournalState>(
        listener: (context, state) {
          if (state is JournalError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error), backgroundColor: AppTheme.crimson),
            );
          } else if (state is JournalOperationSuccess) {
            setState(() {});
          }
        },
        builder: (context, state) {
          final drafts = StorageService().getJournalDrafts();

          if (state is JournalLoading) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.emerald));
          }

          final journals = state is JournalLoaded ? state.journals : <JournalModel>[];

          if (journals.isEmpty && drafts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.edit_note_rounded, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  const Text('Belum ada jurnal yang ditulis.', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  const Text('Tekan tombol di bawah untuk menulis kegiatan hari ini.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppTheme.emerald,
            onRefresh: () => context.read<JournalCubit>().fetchJournals(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                if (drafts.isNotEmpty) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.amber.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_upload_outlined, color: Colors.amber.shade900),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${drafts.length} Draft Offline Tersimpan',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.amber.shade900),
                              ),
                              Text(
                                'Sinkronkan sekarang saat sinyal internet stabil.',
                                style: TextStyle(fontSize: 11, color: Colors.amber.shade800),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => context.read<JournalCubit>().syncOfflineDrafts(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          child: const Text('SYNC', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ],
                ...journals.map((j) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildJournalCard(j),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildJournalCard(JournalModel j) {
    Color statusColor = Colors.amber.shade800;
    String statusLabel = 'Menunggu Verifikasi';
    final isEditable = j.status != 'approved' && j.status != 'disetujui';

    if (j.status == 'approved' || j.status == 'disetujui') {
      statusColor = Colors.green.shade700;
      statusLabel = 'Disetujui';
    } else if (j.status == 'rejected' || j.status == 'ditolak') {
      statusColor = Colors.red.shade700;
      statusLabel = 'Perlu Revisi';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                j.tanggal,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryNavy),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Minggu Ke-${j.mingguKe} • ${j.durasiJam.round()} Jam Kerja',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Text(
            j.kegiatan,
            style: const TextStyle(fontSize: 13, color: AppTheme.secondaryNavy, height: 1.4),
          ),
          if (j.catatanPembimbing != null && j.catatanPembimbing!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Catatan Guru: ${j.catatanPembimbing}',
                style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
              ),
            ),
          ],
          if (j.fotos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: j.fotos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, pIdx) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      j.fotos[pIdx].url,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 64,
                        height: 64,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (isEditable) ...[
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    final cubit = context.read<JournalCubit>();
                    final updated = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JournalEditorPage(existingJournal: j),
                      ),
                    );
                    if (updated == true && mounted) {
                      cubit.fetchJournals();
                    }
                  },
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit', style: TextStyle(fontSize: 12)),
                ),
                TextButton.icon(
                  onPressed: () => _confirmDelete(j),
                  icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.crimson),
                  label: const Text('Hapus', style: TextStyle(fontSize: 12, color: AppTheme.crimson)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
