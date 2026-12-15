import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const Color plateGreen = Color(0xFF176744);
const Color plateMint = Color(0xFFE8F7E5);

Future<void> showQuarterHalf(
  BuildContext context,
) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Quarter-Quarter Half',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: plateGreen,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        color: plateGreen,
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Malaysian Healthy Plate diagram
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/healthyPlate.png',
                      width: double.infinity,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox(
                          height: 180,
                          child: Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Center(
                    child: Text(
                      'Figure 1 : Malaysian Healthy Plate',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Follow the Quarter-Quarter-Half Concept',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: plateGreen,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Plate portion explanations
                  _portionInfo(
                    fraction: '¼',
                    title: 'Rice, Cereals and Tubers',
                    examples:
                        'Brown rice, wholegrain bread, noodles, sweet potato.',
                    icon: Icons.arrow_upward,
                  ),

                  _portionInfo(
                    fraction: '¼',
                    title: 'Protein',
                    examples:
                        'Fish, chicken, meat, eggs, tofu and tempeh.',
                    icon: Icons.arrow_upward,
                  ),

                  _portionInfo(
                    fraction: '½',
                    title: 'Vegetables and Fruits',
                    examples:
                        'Spinach, broccoli, carrots, apples and oranges.',
                    icon: Icons.arrow_upward,
                  ),

                  const SizedBox(height: 14),

                  const Divider(),

                  const Text(
                    'Other Healthy Eating Tips',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: plateGreen,
                    ),
                  ),

                  const SizedBox(height: 8),

                  _tipInfo(
                    '1.',
                    'Drink plain water or unsweetened beverages with meals.',
                  ),
                  _tipInfo(
                    '2.',
                    'Consume milk or milk products as recommended.',
                  ),
                  _tipInfo(
                    '3.',
                    'Add legumes (kekacang) as snacks if they are not included in your main meals.',
                  ),
                  _tipInfo(
                    '4.',
                    'Limit extra sauces and gravies high in salt, sugar and fat.',
                  ),

                  const SizedBox(height: 14),

                  // Reminder
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: plateMint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      children: [
                        Text(
                          'SUGGESTION',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: plateGreen,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'DiaNutra really encourage you to follow this concept for your daily main meals. This concept have been suggested by Ministry of Health Malaysia since 2020.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12),
                        ),
                        SizedBox(height: 5),
                        Text(
                          '1 complete plate = 1 serving portion in DiaNutra.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: plateGreen,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Source
                  Wrap(
                    children: [
                      const Text(
                        'Source: Ministry of Health Malaysia, ',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                      InkWell(
                        onTap: () async {
                          final uri = Uri.parse(
                            'https://hq.moh.gov.my/nutrition/wp-content/uploads/2024/03/latest-01.Buku-MDG-2020_12Mac2024.pdf',
                          );

                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        child: const Text(
                          'Malaysian Dietary Guidelines 2020',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const Text(
                        ', Figure 1.4.',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Close button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: plateGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Got It'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

// Portion information
Widget _portionInfo({
  required String fraction,
  required String title,
  required String examples,
  required IconData icon,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: plateMint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            fraction,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: plateGreen,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: plateGreen,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: plateGreen,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                examples,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// Healthy eating tips
Widget _tipInfo(String number, String description) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: plateGreen,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            description,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    ),
  );
}
