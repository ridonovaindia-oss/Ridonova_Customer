import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../core/constants/app_colors.dart';

class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ridonova Privacy Policy',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  Gap(8),
                  Text(
                    'Effective Date: February 20, 2025\nLast Updated: February 20, 2025',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  Gap(16),
                  Divider(),
                  Gap(16),
                  
                  _PolicySection(
                    title: '1. Introduction',
                    content: 'Welcome to Ridonova ("we," "our," or "us"). We respect your privacy and are committed to protecting your personal data. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application (Ridonova Customer App) and related ride-booking services.\n\nPlease read this privacy policy carefully. If you do not agree with the terms of this privacy policy, please do not access or use the application.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '2. Information We Collect',
                    content: 'We collect information that identifies, relates to, describes, references, or is capable of being associated with you ("Personal Data").\n\n'
                        '• Profile & Contact Data: Name, phone number, email address, profile picture, and emergency contact details.\n'
                        '• Location Data: Precise geolocation data (GPS and network-based) when the app is running in the foreground or background to match you with nearby drivers, track rides in real-time, and ensure safety.\n'
                        '• Payment & Transaction Data: Payment card details, UPI IDs, wallet information, and ride transaction history processed securely through PCI-DSS compliant payment gateways.\n'
                        '• Device & Technical Data: Device IP address, operating system, unique device identifiers, app version, and mobile network information.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '3. How We Use Your Information',
                    content: 'We use the collected information for various business and operational purposes, including:\n\n'
                        '• Matching & Transportation Services: Connecting riders with verified captains/drivers and facilitating navigation and ride completion.\n'
                        '• Payment Processing: Facilitating secure transactions, fare calculations, and generating ride receipts.\n'
                        '• Safety & Security: Verifying user identity, tracking rides in progress, providing emergency SOS assistance, and preventing fraud.\n'
                        '• Customer Support: Resolving disputes, answering inquiries, and troubleshooting app issues.\n'
                        '• Notifications & Communications: Sending ride updates, OTP verifications, promotional offers, and service announcements.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '4. Data Sharing & Disclosure',
                    content: 'We may share your information with:\n\n'
                        '• Drivers / Captains: Your pickup/drop location, name, and phone number are shared with the assigned driver to complete the ride.\n'
                        '• Service Providers: Third-party cloud hosting, mapping services (Google Maps), and payment processors bound by strict confidentiality agreements.\n'
                        '• Legal Authorities: When required by law, court orders, or government regulations to protect safety, investigate fraud, or comply with legal processes.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '5. Data Security & Retention',
                    content: 'We implement robust administrative, technical, and physical security measures to protect your personal data against unauthorized access, loss, or alteration. We retain your personal data as long as your account remains active or as needed to provide services and comply with legal obligations.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '6. Your Rights & Choices',
                    content: '• Access & Update: You can view and update your profile details anytime within the app profile settings.\n'
                        '• Location Permissions: You can enable or disable location access via your device settings (note: disabling location may impair ride booking functionality).\n'
                        '• Account Deletion: You can request account deletion by contacting our support team or through the app settings.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '7. Children\'s Privacy',
                    content: 'Our services are not directed to individuals under the age of 18. We do not knowingly collect personal information from minors.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '8. Changes to This Privacy Policy',
                    content: 'We may update this Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on this page and updating the "Last Updated" date.',
                  ),
                  Gap(16),
                  _PolicySection(
                    title: '9. Contact Us',
                    content: 'If you have any questions, concerns, or requests regarding this Privacy Policy, please contact us at:\n\n'
                        'Email: support@ridonova.com\n'
                        'Phone: +91 98765 43210\n'
                        'Address: Ridonova Technologies, Tech Park, Bangalore, India',
                    isLast: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String title;
  final String content;
  final bool isLast;

  const _PolicySection({required this.title, required this.content, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const Gap(6),
        Text(
          content,
          style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textSecondary),
        ),
        if (!isLast) ...[
          const Gap(12),
          const Divider(height: 1),
        ],
      ],
    );
  }
}
