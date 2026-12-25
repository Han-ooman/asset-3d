import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const MaterialApp(
  debugShowCheckedModeBanner: false,
  home: Sambas(),
));

class Sambas extends StatefulWidget {
  const Sambas({super.key});
  @override
  State<Sambas> createState() => _SambasState();
}

class _SambasState extends State<Sambas> {
  HttpServer? server;
  final relay = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  static final endpoint = Uri.parse('https://jelajah-sambas-kota-hidup.luminousjasmine256.chatgpt.site/api/duo');
  late final Future<WebViewController> game = start();
  static const files = {
    'logo.png':'image/png',
    'musik.mp3':'audio/mpeg',
    'burung.mp3':'audio/mpeg',
    'index.html':'text/html; charset=utf-8',
    'race.html':'text/html; charset=utf-8',
    'world.js':'application/javascript; charset=utf-8',
    'race.js':'application/javascript; charset=utf-8',
    'map.glb':'model/gltf-binary',
    'bidar.glb':'model/gltf-binary',
    'Jelajah-Sambas-V2.glb':'model/gltf-binary',
    'Jelajah-Putri.glb':'model/gltf-binary',
    'jami.glb':'model/gltf-binary',
  };

  Future<void> serve(HttpRequest req) async {
    final res = req.response;
    final name = req.uri.pathSegments.join('/');
    try {
      if (name == 'api/duo' && req.method == 'POST') {
        if (req.headers.contentType?.mimeType != 'application/json' ||
            req.contentLength < 0 || req.contentLength > 1024 ||
            req.headers.value('origin') != 'http://127.0.0.1:${server?.port}') {
          res.statusCode = 403;
          return;
        }
        final upstream = await relay.postUrl(endpoint);
        upstream.followRedirects = false;
        upstream.headers.contentType = ContentType.json;
        upstream.contentLength = req.contentLength;
        await upstream.addStream(req);
        final response = await upstream.close().timeout(const Duration(seconds: 5));
        res.headers.contentType = ContentType.json;
        res.headers.set('Cache-Control', 'no-store');
        res.statusCode = response.statusCode;
        await res.addStream(response);
        return;
      }
      if (!files.containsKey(name) || req.method != 'GET') {
        res.statusCode = 404;
        return;
      }
      final data = await rootBundle.load('assets/game/$name');
      res.headers.set(HttpHeaders.contentTypeHeader, files[name]!);
      if (name.endsWith('.mp3')) {
        res.headers.set('Accept-Ranges','bytes');
        final range = RegExp(r'^bytes=(\d+)-(\d*)$').firstMatch(req.headers.value('range') ?? '');
        if (range != null) {
          final start = int.parse(range[1]!);
          final size = data.lengthInBytes;
          final last = int.tryParse(range[2]!) ?? size-1;
          final end = last >= size ? size-1 : last;
          if (start > end) {
            res.statusCode = 416;
            return;
          }
          res.statusCode = 206;
          res.headers.set('Content-Range','bytes $start-$end/$size');
          res.contentLength = end-start+1;
          res.add(data.buffer.asUint8List(data.offsetInBytes+start, end-start+1));
          return;
        }
      }
      res.contentLength = data.lengthInBytes;
      res.add(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      res.statusCode = 500;
    } finally {
      await res.close();
    }
  }

  Future<WebViewController> start() async {
    final local = await HttpServer.bind(InternetAddress.loopbackIPv4, 38741);
    if (!mounted) {
      await local.close(force:true);
      throw StateError('Halaman ditutup');
    }
    server = local;
    local.listen(serve);
    final origin = 'http://127.0.0.1:${local.port}/';
    final view = WebViewController();
    await view.setJavaScriptMode(JavaScriptMode.unrestricted);
    await view.addJavaScriptChannel('GameExit', onMessageReceived: (message) {
      if (message.message == 'exit' && Platform.isAndroid) {
        SystemNavigator.pop();
      } else if (message.message == 'exit') {
        view.reload();
      }
    });
    await view.setNavigationDelegate(NavigationDelegate(
      onNavigationRequest: (request) =>
        request.url.startsWith(origin) || request.url == 'about:blank'
          ? NavigationDecision.navigate : NavigationDecision.prevent,
    ));
    await view.loadRequest(Uri.parse('${origin}index.html'));
    return view;
  }

  @override
  void dispose() {
    relay.close(force:true);
    server?.close(force:true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xffa2d5cc),
    body: SafeArea(child: FutureBuilder<WebViewController>(
      future: game,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Gagal membuka game. ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return WebViewWidget(controller:snapshot.requireData);
      },
    )),
  );
}
