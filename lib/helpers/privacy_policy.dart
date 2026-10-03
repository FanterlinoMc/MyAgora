import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:myagoraz/Widgets/adaptive_appbar.dart';

import '../l10n/app_localizations.dart';

/// The privacy policy, at `/Privacy` — a public route, because Google Play's
/// listing links to it and a reader must reach it without an account.
///
/// REWRITTEN 2026-10-03. What was here before was a Termly template dated
/// **September 2022**: it described a company called "myagoraz" in the
/// abstract, still carried the generator's own placeholders, named data this
/// app never touches, and was English-only, black-on-white, in Arial. Google
/// Play compares this page with the Data Safety form, and the form is filled
/// from `docs/PLAY_DATA_SAFETY.md`, so this text is written from that same
/// inventory — every sentence below traces to a column, a bucket or a call
/// that document proves.
///
/// The two things the old template could not say, and this one does:
///
/// * **Photos are published, not merely stored.** Six of the seven storage
///   buckets are public (verified live, 2026-10-03), so a profile, review,
///   product or store photo is readable by anyone holding its URL, with no
///   sign-in. A reader is entitled to know that before uploading a face.
/// * **An order outlives the account.** Deleting an account removes the person
///   from it and leaves the sale with the shop, because the shop's books need
///   it. `delete_my_account` is written to do exactly that.
///
/// TWO THINGS THE CTO MUST CONFIRM BEFORE THE PLAY LISTING GOES OUT:
///  1. The contact address below is `privacy@myagoraz.com`. It must exist and
///     be read by someone. No personal mailbox is published here.
///  2. Where the hosting provider keeps the data. The text says "servers our
///     providers operate" rather than naming a country, because nothing in
///     this repo proves the region. Name it once you have checked the Supabase
///     project's region, or leave it as it is — vague and true beats precise
///     and wrong.
///
/// Mechanics worth keeping if this file is edited again: the body colour comes
/// from the theme, so the page is readable in dark mode (the old one was
/// `#000000 !important` on a surface that can be near-black); Arabic is a
/// separate document rather than a translation layer, and carries
/// `dir="rtl"`; and the heading sizes follow the app's own scale rather than
/// Arial at 26px.
class Privacy extends StatelessWidget {
  const Privacy({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = AppLocalizations.of(context)?.deviceLanguage == 'ar';
    final onSurface = theme.colorScheme.onSurface;
    final muted = onSurface.withValues(alpha: 0.72);

    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

    final style = '''
<style>
  body { margin: 0; }
  h1 { font-size: 24px; margin: 0 0 4px 0; color: ${hex(onSurface)}; }
  .updated { font-size: 13px; color: ${hex(muted)}; margin: 0 0 20px 0; }
  h2 { font-size: 17px; margin: 24px 0 6px 0; color: ${hex(onSurface)}; }
  p, li { font-size: 14px; line-height: 1.6; color: ${hex(muted)}; }
  ul { padding-inline-start: 20px; margin: 6px 0; }
  strong { color: ${hex(onSurface)}; }
  a { color: ${hex(theme.colorScheme.primary)}; word-break: break-word; }
</style>
''';

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      extendBodyBehindAppBar: true,
      appBar: AdaptiveAppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: ListView(
          children: [
            HtmlWidget(style + (isArabic ? _arabic : _english)),
          ],
        ),
      ),
    );
  }
}

const String _english = '''
<h1>Privacy policy</h1>
<p class="updated">Last updated 3 October 2026 · Agora, by MyAgoraz · Egypt</p>

<p>Agora is a marketplace for local Egyptian brands. This page says what we
collect, why, who else sees it, and how to get rid of it. It describes the app
as it actually works today, not as we hope it will work.</p>

<h2>What we collect</h2>
<ul>
  <li><strong>Your account.</strong> You sign in with Google, which gives us
  your name, your email address and your Google profile photo. We do not
  receive or keep your Google password, and we do not store a Google access
  token.</li>
  <li><strong>What you add yourself.</strong> A display name and photo, and —
  if you open a shop — its name, description, category, phone number, email,
  address and location.</li>
  <li><strong>Orders.</strong> What you ordered, the prices, the shop, the
  status, and for delivery the address and the coordinates used to price it.
  The name and phone number on the order go to the shop, because that is how
  they reach you.</li>
  <li><strong>What you write.</strong> Reviews and their star ratings, chat
  messages between you and a shop, and the photos you attach.</li>
  <li><strong>What you keep.</strong> Your cart, your favourites and the shops
  you follow.</li>
  <li><strong>Notifications.</strong> The notifications we send you, and — if
  you turn them on — a token that identifies this device to the notification
  service so a message can reach it. It is not an advertising identifier and we
  do not use it to profile you.</li>
  <li><strong>Crash reports, on Android.</strong> If the app crashes we may
  receive the technical details of the crash, which include device model and
  app version.</li>
</ul>

<h2>Location</h2>
<p>We use your location for two things: to show shops near you, and to price
delivery by distance. Precise location is used only when you ask for it, by
tapping "use my location" or by allowing it for the map. You can refuse, and
the app still works: you type an address instead. We do not track you in the
background, and there is no live tracking of a delivery.</p>

<h2>Photos are public</h2>
<p><strong>Read this before you upload a photo of yourself.</strong> Profile
photos, review photos, product photos and shop photos are stored so that
anyone with the link can open them, without signing in — the same way an image
on a public website can be opened by anyone who has its address. We do not
publish a directory of those links, but we cannot promise a link stays private
once it exists. If that is not what you want, do not upload the photo.</p>

<h2>Who else sees your data</h2>
<ul>
  <li><strong>The shop you order from</strong> sees your order, and the name,
  phone number and address on it.</li>
  <li><strong>Other people in the app</strong> see what you publish: your
  display name and photo, your reviews, and your posts if you run a shop.</li>
  <li><strong>Our service providers,</strong> who process data on our behalf
  and not for their own purposes: Supabase (database, sign-in, file storage and
  live updates) and Google Firebase (crash reports and notifications), on
  servers our providers operate.</li>
  <li><strong>Google Maps Platform</strong> receives the coordinates or the
  address you ask us to look up, so it can draw the map and resolve the place.
  That is Google's service, under Google's own terms.</li>
  <li><strong>Nobody else.</strong> We do not sell your data, we do not share
  it with advertisers, and there is no advertising network in this app.</li>
</ul>

<h2>How long we keep it</h2>
<p>Your account and everything attached to it stays until you delete it. Orders
are different: a completed order stays with the shop as its sales record, which
a business needs for its own books. When you delete your account we take your
name, phone number and address out of those orders, so the sale remains and the
person does not.</p>

<h2>Deleting your account</h2>
<p>In the app, open Settings and choose <strong>Delete my account</strong>. It
removes your profile, your reviews and the votes on them, your favourites, your
cart, your chats and your notifications, and it takes your details out of past
orders as described above. If you run a shop, deleting your account closes the
shop for good, and the app will ask you to confirm that first. A shop with
orders still in progress has to finish or cancel them first, so that nobody is
left waiting. Deletion cannot be undone, by you or by us.</p>

<h2>Your choices</h2>
<ul>
  <li><strong>Notifications:</strong> Settings → Notifications lets you switch
  off any kind, and set quiet hours when nothing pops up on your screen.</li>
  <li><strong>Location:</strong> refuse it, or withdraw it in your phone's
  settings. Delivery pricing then needs an address you type.</li>
  <li><strong>Language:</strong> English or Arabic, in Settings.</li>
</ul>

<h2>Keeping it safe</h2>
<p>Everything travels over an encrypted connection (HTTPS). The database
enforces, row by row, that you can read and change only your own data — your
cart, your chats, your orders — and a shop's own records are reachable only by
its owner.</p>

<h2>Children</h2>
<p>Agora is not meant for children under 13, and we do not knowingly collect
their data. If you believe a child has an account, write to us and we will
remove it.</p>

<h2>Changes</h2>
<p>If we change what we collect, we change this page and the date at the top of
it. If the change is significant, we will say so in the app rather than hope
you notice.</p>

<h2>Contact</h2>
<p>Questions, or a request about your data:
<a href="mailto:privacy@myagoraz.com">privacy@myagoraz.com</a>.</p>
''';

const String _arabic = '''
<div dir="rtl" lang="ar">
<h1>سياسة الخصوصية</h1>
<p class="updated">آخر تحديث 3 أكتوبر 2026 · أجورا من MyAgoraz · مصر</p>

<p>أجورا سوق للبراندات المصرية المحلية. توضح هذه الصفحة ما نجمعه ولماذا، ومن
يراه غيرنا، وكيف تحذفه. وهي تصف التطبيق كما يعمل اليوم فعلًا، لا كما نتمنى أن
يعمل.</p>

<h2>ما نجمعه</h2>
<ul>
  <li><strong>حسابك.</strong> تسجّل الدخول بحساب Google، فيصل إلينا اسمك
  وبريدك الإلكتروني وصورة ملفك في Google. لا نستلم كلمة مرورك ولا نحفظها، ولا
  نخزّن رمز وصول خاصًا بـ Google.</li>
  <li><strong>ما تضيفه بنفسك.</strong> اسم للعرض وصورة، وإذا فتحت متجرًا فاسمه
  ووصفه وتصنيفه ورقم هاتفه وبريده وعنوانه وموقعه.</li>
  <li><strong>الطلبات.</strong> ما طلبته وأسعاره والمتجر وحالة الطلب، وفي
  التوصيل العنوان والإحداثيات المستخدمة في حساب السعر. ويصل الاسم ورقم الهاتف
  المدوّنان على الطلب إلى المتجر، فبهما يتواصل معك.</li>
  <li><strong>ما تكتبه.</strong> المراجعات وتقييماتها بالنجوم، والمحادثات بينك
  وبين المتجر، والصور التي ترفقها.</li>
  <li><strong>ما تحفظه.</strong> سلتك ومفضلاتك والمتاجر التي تتابعها.</li>
  <li><strong>الإشعارات.</strong> الإشعارات التي نرسلها إليك، وإذا شغّلتها
  رمزًا يعرّف هذا الجهاز لخدمة الإشعارات حتى تصل الرسالة إليه. وهو ليس معرّفًا
  إعلانيًا ولا نستخدمه لتحليل سلوكك.</li>
  <li><strong>تقارير الأعطال على أندرويد.</strong> إذا توقف التطبيق قد تصلنا
  تفاصيل العطل التقنية، ومنها طراز الجهاز وإصدار التطبيق.</li>
</ul>

<h2>الموقع</h2>
<p>نستخدم موقعك لأمرين: إظهار المتاجر القريبة منك، وحساب سعر التوصيل بالمسافة.
ولا يُستخدم الموقع الدقيق إلا عندما تطلب ذلك، بالضغط على «استخدم موقعي» أو
بالسماح به للخريطة. ويمكنك الرفض، ويبقى التطبيق يعمل: تكتب العنوان بنفسك. لا
نتتبعك في الخلفية، ولا يوجد تتبّع مباشر لرحلة التوصيل.</p>

<h2>الصور علنية</h2>
<p><strong>اقرأ هذا قبل أن ترفع صورة لنفسك.</strong> تُخزَّن صور الملف
والمراجعات والمنتجات والمتاجر بحيث يستطيع أي شخص لديه الرابط أن يفتحها دون
تسجيل دخول، كما تُفتح أي صورة على موقع علني يعرف أحدٌ عنوانها. نحن لا ننشر
قائمة بهذه الروابط، لكننا لا نضمن بقاء الرابط سرًا بعد وجوده. وإذا لم يكن هذا
ما تريده، فلا ترفع الصورة.</p>

<h2>من يرى بياناتك غيرنا</h2>
<ul>
  <li><strong>المتجر الذي تطلب منه</strong> يرى طلبك والاسم ورقم الهاتف
  والعنوان المدوّنة عليه.</li>
  <li><strong>بقية مستخدمي التطبيق</strong> يرون ما تنشره: اسم العرض وصورتك
  ومراجعاتك، ومنشوراتك إن كنت تدير متجرًا.</li>
  <li><strong>مقدّمو الخدمة لدينا،</strong> ويعالجون البيانات بالنيابة عنا لا
  لأغراضهم: Supabase (قاعدة البيانات وتسجيل الدخول وتخزين الملفات والتحديث
  الفوري) و Google Firebase (تقارير الأعطال والإشعارات)، على خوادم يشغّلها هؤلاء
  المقدّمون.</li>
  <li><strong>خدمة خرائط Google</strong> تستلم الإحداثيات أو العنوان الذي
  تطلب منا البحث عنه، لترسم الخريطة وتحدّد المكان. وهذه خدمة Google وتخضع
  لشروطها.</li>
  <li><strong>ولا أحد غير ذلك.</strong> لا نبيع بياناتك، ولا نشاركها مع
  المعلنين، ولا توجد في التطبيق أي شبكة إعلانات.</li>
</ul>

<h2>مدة الاحتفاظ</h2>
<p>يبقى حسابك وكل ما يتصل به حتى تحذفه. أما الطلبات فمختلفة: يبقى الطلب المكتمل
لدى المتجر كسجل مبيعات له، وهو ما يحتاجه أي عمل لدفاتره. وعند حذف حسابك نُزيل
اسمك ورقم هاتفك وعنوانك من تلك الطلبات، فتبقى البيعة ويختفي الشخص.</p>

<h2>حذف حسابك</h2>
<p>من التطبيق، افتح الإعدادات واختر <strong>حذف حسابي</strong>. يُحذف ملفك
ومراجعاتك والتصويتات عليها ومفضلاتك وسلتك ومحادثاتك وإشعاراتك، وتُزال بياناتك
من الطلبات السابقة كما ورد أعلاه. وإذا كنت تدير متجرًا فإن حذف حسابك يغلق
المتجر نهائيًا، وسيطلب التطبيق تأكيد ذلك أولًا. والمتجر الذي لديه طلبات قائمة
عليه إنهاؤها أو إلغاؤها أولًا حتى لا يبقى أحد في الانتظار. ولا يمكن التراجع عن
الحذف، لا منك ولا منا.</p>

<h2>خياراتك</h2>
<ul>
  <li><strong>الإشعارات:</strong> الإعدادات ← الإشعارات، لإيقاف أي نوع منها
  وتحديد ساعات هدوء لا يظهر فيها شيء على شاشتك.</li>
  <li><strong>الموقع:</strong> ارفضه، أو اسحب الإذن من إعدادات هاتفك. وسيحتاج
  حساب التوصيل بعدها إلى عنوان تكتبه.</li>
  <li><strong>اللغة:</strong> العربية أو الإنجليزية، من الإعدادات.</li>
</ul>

<h2>كيف نحميها</h2>
<p>كل شيء يمر عبر اتصال مشفّر (HTTPS). وتفرض قاعدة البيانات، صفًا بصف، ألا
تقرأ أو تعدّل إلا بياناتك أنت — سلتك ومحادثاتك وطلباتك — وسجلات كل متجر لا
يصل إليها إلا صاحبه.</p>

<h2>الأطفال</h2>
<p>أجورا غير موجّه للأطفال دون الثالثة عشرة، ولا نجمع بياناتهم عن علم. وإذا
كنت تعتقد أن طفلًا يملك حسابًا فاكتب إلينا وسنحذفه.</p>

<h2>التغييرات</h2>
<p>إذا تغيّر ما نجمعه، نغيّر هذه الصفحة والتاريخ في أعلاها. وإذا كان التغيير
جوهريًا فسنقوله داخل التطبيق بدلًا من انتظار أن تلاحظه.</p>

<h2>للتواصل</h2>
<p>للأسئلة أو لطلب يخص بياناتك:
<a href="mailto:privacy@myagoraz.com">privacy@myagoraz.com</a>.</p>
</div>
''';
