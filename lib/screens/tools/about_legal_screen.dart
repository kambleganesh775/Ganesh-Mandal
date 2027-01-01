import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../../widgets/brand_logo.dart';

/// Displays Developer contact info, Privacy Policy, Terms & Conditions, and Disclaimer.
class AboutLegalScreen extends StatelessWidget {
  const AboutLegalScreen({super.key, required this.controller});

  final AppController controller;

  static const String developerName = 'Ganesh Dilip Kamble';
  static const String developerEmail = 'kambleganesh775@gmail.com';

  Future<void> _emailDeveloper(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: developerEmail,
      queryParameters: {'subject': 'Gopal Krishna Mandal App Support'},
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(controller.l10n.t('ईमेल अॅप उघडता आले नाही.', 'Unable to open email app.'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;
    final isEn = l10n.isEnglish;

    Widget sectionCard({
      required IconData icon,
      required String title,
      required String body,
    }) {
      return Card(
        child: ExpansionTile(
          leading: Icon(icon, color: AppTheme.accent),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(
              body,
              style: const TextStyle(color: AppTheme.ink, fontSize: 13.5, height: 1.55),
            ),
          ],
        ),
      );
    }

    final privacyBody = isEn
        ? '''1. Data We Collect
We collect only the information entered by authorized Mandal members: user profile details (name, email, phone), contributor records, contribution payments, receipts, expenses, budgets, and festival planning entries.

2. How Data Is Stored & Secured
All records are securely stored on Supabase PostgreSQL with Row Level Security (RLS). Only Admin-approved users can access Mandal data according to their assigned permissions.

3. Third-Party Sharing
We do NOT sell, rent, or share personal or financial data with any third-party advertisers or marketers. Data is shared only when you explicitly tap Share (e.g. sharing a PDF receipt on WhatsApp).

4. Data Control
You may contact the Admin or Developer to update or remove your account data at any time.'''
        : '''१. आम्ही कोणती माहिती संकलित करतो
फक्त अधिकृत मंडळ सदस्यांनी भरलेली माहिती जतन केली जाते: user प्रोफाइल (नाव, ईमेल, मोबाईल), वर्गणीदार नोंदी, भरणा नोंदी, पावत्या, खर्च, अंदाजपत्रक व उत्सव नियोजन.

२. डेटा सुरक्षा
सर्व नोंदी Supabase PostgreSQL मध्ये Row Level Security (RLS) सह सुरक्षितपणे जतन होतात. फक्त Admin ने मंजूर केलेल्या users ना त्यांच्या permissions नुसारच डेटा दिसतो.

३. माहितीची देवाणघेवाण
आम्ही कोणताही वैयक्तिक किंवा आर्थिक डेटा इतर कोणत्याही कंपनीला विकत किंवा शेअर करत नाही. तुम्ही स्वतः WhatsApp/Share बटण दाबल्यावरच पावती शेअर होते.

४. डेटा नियंत्रण
तुमच्या खात्यातील माहिती बदलण्यासाठी किंवा काढण्यासाठी कधीही Admin किंवा Developer शी संपर्क साधा.''';

    final termsBody = isEn
        ? '''1. Authorized Use Only
This application is intended solely for authorized members and office bearers of Gopal Krishna Nagar Rahivasi Mandal.

2. Admin Approval & Permissions
New accounts remain in Pending status until approved by an Admin. Users must only perform actions permitted by their assigned role and permissions.

3. Accuracy of Records
Users are responsible for verifying payment amounts (especially UPI/Bank receipts) before issuing official receipts or recording expenses.

4. Account Security
Do not share your login password with others. Notify the Admin immediately if you suspect unauthorized access.'''
        : '''१. फक्त अधिकृत वापर
हे app फक्त गोपाळ कृष्ण नगर रहिवासी मंडळाच्या अधिकृत सदस्य व पदाधिकाऱ्यांसाठी आहे.

२. Admin मंजुरी आणि Permissions
नवीन खाते Admin ने मंजूर करेपर्यंत Pending स्थितीत राहते. प्रत्येक user ने फक्त दिलेल्या permissions नुसारच वापर करावा.

३. नोंदींची अचूकता
पावती तयार करण्यापूर्वी (विशेषतः UPI / बँक भरणा) रक्कम खरोखर जमा झाल्याची खात्री करण्याची जबाबदारी संबंधित user ची असेल.

४. खाते सुरक्षा
तुमचा पासवर्ड इतरांशी शेअर करू नका. संशयास्पद वापर आढळल्यास तात्काळ Admin ला कळवा.''';

    final disclaimerBody = isEn
        ? '''• This app is an internal accounting and festival management tool for Gopal Krishna Nagar Rahivasi Mandal.
• The app does NOT directly process, hold, or guarantee UPI/bank transactions. All UPI links/QR codes redirect to external UPI apps. Please verify funds received in the official Mandal bank account before issuing receipts.
• Generated Profit & Loss and Balance Sheet PDFs are based strictly on data entered by authorized users and are intended for Mandal review and record keeping.
• The developer is not liable for errors caused by incorrect manual entries or unauthorized credential sharing.'''
        : '''• हे app गोपाळ कृष्ण नगर रहिवासी मंडळाचे अंतर्गत हिशोब आणि उत्सव व्यवस्थापनाचे साधन आहे.
• हे app थेट UPI किंवा बँक व्यवहार करत नाही किंवा पैसे साठवत नाही. UPI QR/लिंक फक्त बाहेरील UPI app उघडतात. पावती देण्यापूर्वी अधिकृत बँक खात्यात रक्कम जमा झाल्याची खात्री करावी.
• नफा-तोटा आणि ताळेबंद PDF रिपोर्ट हे फक्त users ने भरलेल्या नोंदींवर आधारित आहेत.
• चुकीच्या manual entry मुळे किंवा पासवर्ड शेअर केल्यामुळे होणाऱ्या कोणत्याही त्रुटीस developer जबाबदार राहणार नाही.''';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('माहिती, अटी व Developer', 'About, Legal & Developer')),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const BrandLogo(size: 68),
                  const SizedBox(height: 12),
                  Text(
                    isEn ? AppConstants.mandalNameEn : AppConstants.mandalNameMr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.wine,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isEn
                        ? 'Est. ${AppConstants.mandalEstYear} · Reg. No. ${AppConstants.mandalRegEn} · v1.1.4'
                        : 'स्थापना: १९८९ · रजि. क्र. ${AppConstants.mandalRegMr} · आवृत्ती 1.1.4',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.soft,
                child: Icon(Icons.code_rounded, color: AppTheme.accent),
              ),
              title: const Text(developerName, style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('App Developer', 'App Developer'),
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    developerEmail,
                    style: TextStyle(color: AppTheme.wine, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ],
              ),
              trailing: IconButton(
                tooltip: l10n.t('ईमेल पाठवा', 'Send email'),
                icon: const Icon(Icons.email_outlined, color: AppTheme.accent),
                onPressed: () => _emailDeveloper(context),
              ),
              onTap: () => _emailDeveloper(context),
            ),
          ),
          const SizedBox(height: 14),
          sectionCard(
            icon: Icons.privacy_tip_outlined,
            title: l10n.t('गोपनीयता धोरण (Privacy Policy)', 'Privacy Policy'),
            body: privacyBody,
          ),
          const SizedBox(height: 10),
          sectionCard(
            icon: Icons.description_outlined,
            title: l10n.t('अटी व शर्ती (Terms & Conditions)', 'Terms & Conditions'),
            body: termsBody,
          ),
          const SizedBox(height: 10),
          sectionCard(
            icon: Icons.warning_amber_rounded,
            title: l10n.t('अस्वीकरण (Disclaimer)', 'Disclaimer'),
            body: disclaimerBody,
          ),
          const SizedBox(height: 18),
          Text(
            '© ${DateTime.now().year} ${AppConstants.mandalNameEn}\nDeveloped by $developerName',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.5),
          ),
        ],
      ),
      ),
    );
  }
}
