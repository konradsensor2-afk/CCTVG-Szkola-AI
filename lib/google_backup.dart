import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class GoogleBackup {
  static const scope='https://www.googleapis.com/auth/drive.appdata';
  static const limit=30*1024*1024;
  final GoogleSignIn google=GoogleSignIn(scopes:[scope]);
  String? get email=>google.currentUser?.email;
  Future<Map<String,String>> headers() async {
    final account=google.currentUser??await google.signInSilently()??await google.signIn();
    if(account==null)throw Exception('Anulowano logowanie Google.');
    if(!await google.canAccessScopes([scope]) && !await google.requestScopes([scope]))throw Exception('Brak zgody na prywatną przestrzeń Drive.');
    return account.authHeaders;
  }
  Future<void> disconnect() async {await google.signOut();}
  void check(http.Response r){if(r.statusCode<200||r.statusCode>=300)throw Exception('Google Drive: HTTP '+r.statusCode.toString()+'. Sprawdź OAuth.');}
  Future<void> upload(Map<String,dynamic> snapshot) async {
    final h=await headers();
    final bytes=utf8.encode(jsonEncode(snapshot));
    if(bytes.length>limit)throw Exception('Kopia przekracza 30 MB.');
    final r=await http.post(Uri.https('www.googleapis.com','/upload/drive/v3/files',{'uploadType':'resumable'}),
      headers:{...h,'Content-Type':'application/json; charset=UTF-8','X-Upload-Content-Type':'application/json','X-Upload-Content-Length':bytes.length.toString()},
      body:jsonEncode({'name':'cctvg-szkola-backup.json','parents':['appDataFolder'],'mimeType':'application/json'})).timeout(const Duration(seconds:60));
    check(r);
    final url=Uri.tryParse(r.headers['location']??'');
    if(url==null||url.scheme!='https'||!['www.googleapis.com','upload.googleapis.com'].contains(url.host))throw Exception('Niepoprawny adres sesji Drive.');
    check(await http.put(url,headers:{...h,'Content-Type':'application/json'},body:bytes).timeout(const Duration(minutes:3)));
  }
  Future<Map<String,dynamic>> download()async{
    final h=await headers();
    final r=await http.get(Uri.https('www.googleapis.com','/drive/v3/files',{'spaces':'appDataFolder','q':"name = 'cctvg-szkola-backup.json' and trashed = false",'orderBy':'modifiedTime desc','pageSize':'1','fields':'files(id,size,modifiedTime)'}),headers:h).timeout(const Duration(seconds:60));
    check(r);
    final files=jsonDecode(r.body)['files'] as List;
    if(files.isEmpty)throw Exception('Brak kopii na tym koncie Google.');
    final file=files.first as Map;
    if((int.tryParse(file['size'].toString())??limit+1)>limit)throw Exception('Kopia przekracza limit.');
    final id=file['id'] as String;
    final result=await http.get(Uri.https('www.googleapis.com','/drive/v3/files/$id',{'alt':'media'}),headers:h).timeout(const Duration(minutes:3));
    check(result);
    if(result.bodyBytes.length>limit)throw Exception('Kopia za duża.');
    return Map<String,dynamic>.from(jsonDecode(utf8.decode(result.bodyBytes)));
  }
}
