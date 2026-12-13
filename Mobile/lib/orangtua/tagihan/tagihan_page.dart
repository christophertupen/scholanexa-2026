import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';
import '../widgets/ortu_header.dart';

/// Tab Tagihan sementara: pembayaran menyusul di Iterasi 3.
class TagihanOrtuPage extends StatelessWidget {
  const TagihanOrtuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Column(
        children: [
          OrtuHeader(
            title: 'Tagihan',
            subtitle: 'Pantau tagihan sekolah anak Anda.',
          ),
          Expanded(
            child: Center(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Tagihan belum tersedia',
                description:
                    'Pembayaran dan riwayat tagihan akan hadir pada tahap '
                    'berikutnya.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
