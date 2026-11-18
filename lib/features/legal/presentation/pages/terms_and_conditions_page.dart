import 'package:flutter/material.dart';

/// Terms & Conditions screen.
class TermsAndConditionsPage extends StatelessWidget {
  const TermsAndConditionsPage({super.key});

  static const String _html = r'''
<h1>Terms and Conditions</h1>
<p>Last updated: <time datetime="2026-11-18">18 November 2026</time></p>
<p>These Terms and Conditions ("Terms") govern Your access to and use of the Thoothu application and services (the "Service"). By accessing or using the Service, You agree to be bound by these Terms. If You disagree with any part of the Terms, You may not access the Service.</p>

<h2>1. Acceptance of Terms</h2>
<p>By creating an account or using the Service, You confirm that You have read, understood, and agree to be bound by these Terms and by Our Privacy Policy. If You are using the Service on behalf of an organisation, You represent that You have authority to bind that organisation to these Terms.</p>

<h2>2. Eligibility</h2>
<p>You must be at least 16 years of age to use the Service. By using the Service, You represent and warrant that You meet this age requirement and that You have the legal capacity to enter into these Terms.</p>

<h2>3. Your Account</h2>
<p>You are responsible for maintaining the confidentiality of Your account credentials and for all activities that occur under Your account. You agree to notify Us immediately of any unauthorised use of Your account. We are not liable for any loss or damage arising from Your failure to protect Your account.</p>

<h2>4. User Content</h2>
<p>You retain ownership of the content You create and send through the Service (including letters, replies, and attachments). By using the Service, You grant Us a limited licence to store, transmit, and display that content solely for the purpose of providing the Service to You and Your connected partner.</p>
<p>You agree not to use the Service to send content that is unlawful, harmful, threatening, abusive, harassing, defamatory, obscene, or otherwise objectionable.</p>

<h2>5. Partner Connections</h2>
<p>The Service is designed for one-to-one communication between connected partners. You may connect with another user through an invite code or a partner request. You are responsible for the content You share with Your partner. Either party may disconnect at any time, which hides previously shared letters from both sides.</p>

<h2>6. Prohibited Conduct</h2>
<p>You agree not to:</p>
<ul>
<li>Use the Service for any unlawful purpose or in violation of any applicable law.</li>
<li>Attempt to gain unauthorised access to the Service, other accounts, or related systems.</li>
<li>Interfere with or disrupt the integrity or performance of the Service.</li>
<li>Upload or transmit viruses, malware, or any other harmful code.</li>
<li>Impersonate another person or misrepresent Your identity.</li>
<li>Collect or harvest information about other users without their consent.</li>
</ul>

<h2>7. Intellectual Property</h2>
<p>The Service, including its design, features, and underlying technology, is owned by Thoothu and protected by applicable intellectual property laws. You may not copy, modify, distribute, sell, or lease any part of the Service without Our prior written permission.</p>

<h2>8. Termination</h2>
<p>We may suspend or terminate Your access to the Service at any time, with or without cause or notice, if We believe You have violated these Terms. You may delete Your account at any time through the in-app account settings. Upon termination, Your right to use the Service ceases immediately.</p>

<h2>9. Limitation of Liability</h2>
<p>To the maximum extent permitted by law, Thoothu shall not be liable for any indirect, incidental, special, consequential, or punitive damages, or any loss of profits or revenues, whether incurred directly or indirectly, arising from Your use of the Service.</p>

<h2>10. Disclaimer of Warranties</h2>
<p>The Service is provided on an "as is" and "as available" basis without warranties of any kind, either express or implied, including but not limited to implied warranties of merchantability, fitness for a particular purpose, and non-infringement.</p>

<h2>11. Changes to These Terms</h2>
<p>We reserve the right to modify these Terms at any time. We will notify You of any changes by posting the new Terms on this page and updating the "Last updated" date. Your continued use of the Service after such changes constitutes Your acceptance of the new Terms.</p>

<h2>12. Governing Law</h2>
<p>These Terms shall be governed by and construed in accordance with the laws of Tamil Nadu, India, without regard to its conflict of law provisions.</p>

<h2>13. Contact Us</h2>
<p>If You have any questions about these Terms, You can contact Us:</p>
<ul>
<li>By visiting <a href="https://thoothu.vercel.app/contact-us" rel="external nofollow noopener" target="_blank">this page</a> on Our Website</li>
</ul>
''';

  @override
  Widget build(BuildContext context) {
    final blocks = _parse(_html);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms & Conditions'),
        backgroundColor: const Color(0xFFF8F1EA),
      ),
      backgroundColor: const Color(0xFFF8F1EA),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: blocks,
      ),
    );
  }

  List<Widget> _parse(String html) {
    final widgets = <Widget>[];
    final blockRegex = RegExp(
      r'<(h[1-4]|p|ul)(?:\s[^>]*)?>(.*?)</\1>',
      dotAll: true,
    );
    for (final m in blockRegex.allMatches(html)) {
      final tag = m.group(1)!;
      final inner = m.group(2)!;
      if (tag.startsWith('h')) {
        final level = int.parse(tag[1]);
        widgets.add(_heading(_plain(inner), level));
      } else if (tag == 'p') {
        widgets.add(_paragraph(_inline(inner)));
      } else if (tag == 'ul') {
        final liRegex = RegExp(r'<li[^>]*>(.*?)</li>', dotAll: true);
        for (final li in liRegex.allMatches(inner)) {
          widgets.add(_bullet(_inline(li.group(1)!)));
        }
      }
    }
    return widgets;
  }

  String _plain(String html) => _decode(_stripTags(html)).trim();

  List<TextSpan> _inline(String html) {
    final spans = <TextSpan>[];
    final regex = RegExp(
      r'<(strong|a|time)(?:\s[^>]*)?>(.*?)</\1>|([^<]+)',
      dotAll: true,
    );
    for (final m in regex.allMatches(html)) {
      if (m.group(3) != null) {
        final t = _decode(m.group(3)!);
        if (t.trim().isNotEmpty) spans.add(TextSpan(text: t));
      } else {
        final tag = m.group(1)!;
        final text = _decode(m.group(2)!);
        if (tag == 'strong') {
          spans.add(
            TextSpan(
              text: text,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          );
        } else {
          spans.add(TextSpan(text: text));
        }
      }
    }
    if (spans.isEmpty) spans.add(TextSpan(text: _decode(_stripTags(html))));
    return spans;
  }

  String _stripTags(String html) => html.replaceAll(RegExp(r'<[^>]*>'), '');

  String _decode(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&nbsp;', ' ');

  Widget _heading(String text, int level) {
    final size = switch (level) {
      1 => 24.0,
      2 => 20.0,
      3 => 17.0,
      _ => 15.0,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF2A1216),
          height: 1.3,
        ),
      ),
    );
  }

  Widget _paragraph(List<TextSpan> spans) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(
            fontSize: 14,
            height: 1.6,
            color: Color(0xFF3A2428),
          ),
          children: spans,
        ),
      ),
    );
  }

  Widget _bullet(List<TextSpan> spans) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 6, color: Color(0xFF801D36)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Color(0xFF3A2428),
                ),
                children: spans,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
