import 'dart:convert';
import 'dart:html' as html;

class SeoMetaHelper {
  static void setTitle(String title) {
    html.document.title = title;
  }

  static void setMeta({required String name, required String content}) {
    final existing =
        html.document.querySelector('meta[name="$name"]') as html.MetaElement?;
    if (existing != null) {
      existing.content = content;
      return;
    }
    final meta = html.MetaElement()
      ..name = name
      ..content = content;
    html.document.head?.append(meta);
  }

  static void setProperty({required String property, required String content}) {
    final existing = html.document.querySelector('meta[property="$property"]')
        as html.MetaElement?;
    if (existing != null) {
      existing.setAttribute('content', content);
      return;
    }
    final meta = html.MetaElement()
      ..setAttribute('property', property)
      ..setAttribute('content', content);
    html.document.head?.append(meta);
  }

  static void setCanonical(String url) {
    final existing = html.document.querySelector('link[rel="canonical"]')
        as html.LinkElement?;
    if (existing != null) {
      existing.href = url;
      return;
    }
    final link = html.LinkElement()
      ..rel = 'canonical'
      ..href = url;
    html.document.head?.append(link);
  }

  static void setJsonLd(String id, Map<String, dynamic> data) {
    final scriptId = 'jsonld-$id';
    html.ScriptElement? script =
        html.document.getElementById(scriptId) as html.ScriptElement?;
    final content = jsonEncode(data);
    if (script == null) {
      script = html.ScriptElement()
        ..type = 'application/ld+json'
        ..id = scriptId
        ..text = content;
      html.document.head?.append(script);
    } else {
      script.text = content;
    }
  }
}
