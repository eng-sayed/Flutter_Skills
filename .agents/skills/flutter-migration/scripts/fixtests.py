# Template tests that expect a refresh flow; only valid to skip when AuthInterceptor has none.
import os,sys
p='test/core/network/php/php_envelope_test.dart'
if os.path.exists(p):
    s=open(p).read()
    if 'ensureInitialized' not in s:
        s=s.replace("void main() {\n","""void main() {
  // `blocked` also fires the app-level session teardown, which needs DI and a
  // navigator. A storage write that never completes parks it at its first step.
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (_) => Completer<Object?>().future,
      );

""",1)
        s="import 'dart:async';\n\nimport 'package:flutter/services.dart';\n"+s
        open(p,'w').write(s)

src=open('lib/src/core/network/interceptors/auth_interceptor.dart').read()
if 'This collection has no refresh-token path' not in src: print('fixtests: interceptor differs, refresh tests left as they are'); sys.exit(0)
reason=" skip: 'Backend has no refresh-token endpoint; AuthInterceptor ends the session.',"
def skip(p,names):
    if not os.path.exists(p): return
    s=open(p).read()
    for n in names:
        i=s.find(n)
        if i<0 or reason in s[i:i+len(n)+120]: continue
        k=s.index(',',i+len(n))+1
        s=s[:k]+reason+s[k:]
    open(p,'w').write(s)
skip('test/core/network/php/php_auth_interceptor_test.dart',['200 {key:unauthenticated} -> one refresh -> retry with new token','retry still unauthenticated -> one refresh, no infinite loop','concurrent unauthenticated 200s trigger exactly ONE refresh'])
skip('test/core/network/dio_network_audit_test.dart',['401 WITH a refresh token: refresh once, then retry with new token','concurrent 401s trigger exactly ONE refresh (single-flight)',"a 401'd multipart upload is retried with a rebuilt, non-empty body"])
