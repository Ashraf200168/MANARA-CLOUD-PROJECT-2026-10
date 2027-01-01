import 'package:flutter/material.dart';

class PublishedAnswerCard extends StatelessWidget {
  const PublishedAnswerCard({super.key, required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final question = item['question']?.toString() ?? 'سؤال';
    final answer = item['answer']?.toString() ?? '';
    final number = item['published_number'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: Colors.white,
        collapsedBackgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(question, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text('${item['topic_name'] ?? ''}${number == null ? '' : ' · سؤال رقم $number'}'),
        children: [
          Align(alignment: Alignment.centerRight, child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('السؤال كاملًا', style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(question, style: const TextStyle(height: 1.65)),
              const SizedBox(height: 12),
              const Text('جواب الشيخ', style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(answer, style: const TextStyle(height: 1.65)),
            ],
          )),
        ],
      ),
    );
  }
}
