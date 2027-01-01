import 'dart:convert';
import 'dart:io' show File;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
// import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthResult {
  final User? user;
  final String? errorMessage;
  final String? errorCode;
  final String? rawErrorMessage;

  const AuthResult({
    this.user,
    this.errorMessage,
    this.errorCode,
    this.rawErrorMessage,
  });

  bool get isSuccess => user != null;

  /// Retorna mensagem amigável acrescida de código e detalhe técnico quando disponível.
  String? get diagnosticErrorMessage {
    if (errorMessage == null && errorCode == null && rawErrorMessage == null) {
      return null;
    }
    final base = errorMessage ?? 'Falha na autenticação.';
    if (errorCode != null && errorCode!.isNotEmpty) {
      final raw = (rawErrorMessage ?? '').trim();
      if (raw.isNotEmpty && !base.contains(raw)) {
        return '$base [${errorCode!}: $raw]';
      }
      return '$base [${errorCode!}]';
    }
    return base;
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/userinfo.profile',
    ],
  );

  Future<AuthResult> signInWithGoogleDetailed() async {
    try {
      if (kIsWeb) {
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.setCustomParameters({'prompt': 'select_account'});

        // Sempre usa signInWithPopup no Flutter Web (sem signInWithRedirect)
        final UserCredential userCredential =
            await FirebaseAuth.instance.signInWithPopup(googleProvider);

        if (userCredential.user != null) {
          await createOrUpdateUserProfile(userCredential.user!);
        }
        return AuthResult(user: userCredential.user);
      } else {
        final GoogleSignInAccount? gUser = await _googleSignIn.signIn();
        if (gUser == null) {
          return const AuthResult(
            errorMessage: 'Login com Google cancelado pelo usuário.',
          );
        }

        final GoogleSignInAuthentication googleAuth = await gUser.authentication;

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        final userCredential = await _auth.signInWithCredential(credential);

        if (userCredential.user != null) {
          await createOrUpdateUserProfile(userCredential.user!);
        }
        return AuthResult(user: userCredential.user);
      }
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        errorCode: e.code,
        rawErrorMessage: e.message,
        errorMessage: _mapGoogleWebOrAuthError(e.code, e.message),
      );
    } catch (e) {
      final rawText = e.toString();
      final raw = rawText.toLowerCase();
      if (raw.contains('invalid-action') || raw.contains('/__/auth/handler')) {
        return AuthResult(
          errorCode: 'invalid-action',
          rawErrorMessage: rawText,
          errorMessage:
              'O domínio de autenticação Web (/__/auth/handler) retornou ação inválida. Use e-mail e senha ou verifique FIREBASE_AUTH_DOMAIN.',
        );
      }
      if (raw.contains('popup_blocked') || raw.contains('popup-blocked')) {
        return AuthResult(
          errorCode: 'popup-blocked',
          rawErrorMessage: rawText,
          errorMessage:
              'O navegador bloqueou a janela de login do Google. Libere pop-ups para este site ou entre com e-mail e senha.',
        );
      }
      return AuthResult(
        errorCode: 'google-signin-error',
        rawErrorMessage: rawText,
        errorMessage:
            'Não foi possível concluir o login com Google. Tente novamente ou use e-mail e senha.',
      );
    }
  }

  String _mapGoogleWebOrAuthError(String code, String? message) {
    final lowerMsg = (message ?? '').toLowerCase();
    if (lowerMsg.contains('invalid-action') ||
        lowerMsg.contains('/__/auth/handler')) {
      return 'O handler de autenticação Web (/__/auth/handler) está indisponível neste domínio. Use e-mail e senha ou configure FIREBASE_AUTH_DOMAIN para alertzone-01.firebaseapp.com.';
    }
    switch (code) {
      case 'popup-blocked':
        return 'O navegador bloqueou o pop-up do Google. Permita pop-ups para este site ou use login por e-mail e senha.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return 'A janela de login do Google foi fechada antes de concluir.';
      case 'unauthorized-domain':
        return 'Este domínio não está autorizado no Firebase Authentication. Tente novamente ou utilize e-mail e senha.';
      case 'web-storage-unsupported':
        return 'Seu navegador bloqueou cookies/armazenamento necessários para o login Google. Libere cookies ou use e-mail e senha.';
      default:
        return _mapFirebaseAuthError(
          FirebaseAuthException(code: code, message: message),
        );
    }
  }

  Future<User?> signInWithGoogle() async {
    final res = await signInWithGoogleDetailed();
    return res.user;
  }

  Future<User?> signInWithApple() async {
    try {
      // TODO: Para mobile (iOS) pode precisar de nonce etc..
      // final appleCredential = await SignInWithApple.getAppleIDCredential(
      //   scopes: [
      //     AppleIDAuthorizationScopes.email,
      //     AppleIDAuthorizationScopes.fullName,
      //   ],
      // );

      // final oauthCredential = OAuthProvider("apple.com").credential(
      //   idToken: appleCredential.identityToken,
      //   accessToken: appleCredential.authorizationCode,
      // );

      // final userCredential = await _auth.signInWithCredential(oauthCredential);

      // if (userCredential.user != null) {
      //   await createOrUpdateUserProfile(userCredential.user!);
      // }
      //
      // return userCredential.user;
      return null;
    } catch (e) {
      print("Erro Apple Login: $e");
      return null;
    }
  }

  Future<User?> signInAnonymously() async {
    final userCred = await _auth.signInAnonymously();
    return userCred.user;
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'O endereço de e-mail informado é inválido.';
      case 'user-disabled':
        return 'Esta conta foi desativada. Entre em contato com o suporte.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Já existe uma conta cadastrada com este e-mail.';
      case 'weak-password':
        return 'A senha é muito fraca. Utilize pelo menos 6 caracteres.';
      case 'too-many-requests':
        return 'Muitas tentativas seguidas. Aguarde alguns instantes e tente novamente.';
      case 'network-request-failed':
        return 'Sem conexão com a internet. Verifique sua rede e tente novamente.';
      case 'operation-not-allowed':
        return 'O login com e-mail e senha não está habilitado no Firebase Auth.';
      default:
        return e.message ?? 'Não foi possível concluir a autenticação. Tente novamente.';
    }
  }

  Future<AuthResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await createOrUpdateUserProfile(user);
      }
      return AuthResult(user: user);
    } on FirebaseAuthException catch (e) {
      return AuthResult(errorMessage: _mapFirebaseAuthError(e));
    } catch (_) {
      return const AuthResult(
        errorMessage: 'Ocorreu um erro inesperado ao entrar. Tente novamente.',
      );
    }
  }

  Future<AuthResult> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cleanName = name.trim();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        if (cleanName.isNotEmpty) {
          await user.updateDisplayName(cleanName);
          await user.reload();
        }
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': cleanName.isNotEmpty ? cleanName : 'Novo Usuário',
          'email': user.email ?? email.trim(),
          'phone': '',
          'contact': '',
          'photoUrl': user.photoURL,
          'createdAt': FieldValue.serverTimestamp(),
          'lastSignIn': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return AuthResult(user: _auth.currentUser ?? user);
    } on FirebaseAuthException catch (e) {
      return AuthResult(errorMessage: _mapFirebaseAuthError(e));
    } catch (_) {
      return const AuthResult(
        errorMessage: 'Ocorreu um erro inesperado ao cadastrar. Tente novamente.',
      );
    }
  }

  Future<void> createOrUpdateUserProfile(User user) async {
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final doc = await userDocRef.get();

    if (!doc.exists) {
      await userDocRef.set({
        'uid': user.uid,
        'name': user.displayName ?? 'Novo Usuário',
        'email': user.email,
        'phone': '',
        'contact': '',
        'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await userDocRef.update({'lastSignIn': FieldValue.serverTimestamp()});
    }
  }

  Future<void> saveMarkerToFirestore({
    required LatLng coordinates,
    required String title,
    required String address,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final newMarkerId = 'marker_${DateTime.now().millisecondsSinceEpoch}';

    await _firestore.collection('map_markers').doc(newMarkerId).set({
      'markerId': newMarkerId,
      'type': 'point',
      'coordinates': GeoPoint(coordinates.latitude, coordinates.longitude),
      'title': title,
      'address': address,
      'userId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProfileData({
    required String uid,
    required String name,
    required String phone,
    required String contact,
  }) async {
    final userDocRef = _firestore.collection('users').doc(uid);
    await userDocRef.update({
      'name': name,
      'phone': phone,
      'contact': contact,
      'isProfileComplete': true,
    });

    await _auth.currentUser?.updateDisplayName(name);
  }

  Future<String?> uploadProfileImage(XFile imageFile, String uid) async {
    try {
      final storageRef = _storage
          .ref()
          .child('user_photos/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg');

      final UploadTask uploadTask;
      if (kIsWeb) {
        final bytes = await imageFile.readAsBytes();
        uploadTask = storageRef.putData(
          bytes,
          SettableMetadata(contentType: 'image/jpeg'),
        );
      } else {
        final file = File(imageFile.path);
        uploadTask = storageRef.putFile(file);
      }
      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();

      await _auth.currentUser?.updatePhotoURL(downloadUrl);

      await _firestore.collection('users').doc(uid).update({
        'photoUrl': downloadUrl,
      });

      return downloadUrl;
    } catch (e) {
      print('Erro no upload da foto: $e');
      return null;
    }
  }

  User? getCurrentUser() {
    return _auth.currentUser;
  }

  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  dynamic _serializeFirestoreValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toUtc().toIso8601String();
    }
    if (value is GeoPoint) {
      return {'lat': value.latitude, 'lng': value.longitude};
    }
    if (value is Map) {
      return value.map(
        (k, v) => MapEntry(k.toString(), _serializeFirestoreValue(v)),
      );
    }
    if (value is List) {
      return value.map(_serializeFirestoreValue).toList();
    }
    return value;
  }

  /// Exporta o perfil e todas as ocorrências do usuário (inclusive anônimo) em JSON legível.
  Future<String> exportUserDataJson() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Nenhum usuário ativo para exportar dados.');
    }

    Map<String, dynamic>? profileData;
    try {
      final profileDoc = await _firestore.collection('users').doc(user.uid).get();
      if (profileDoc.exists) {
        profileData = _serializeFirestoreValue(profileDoc.data())
            as Map<String, dynamic>?;
      }
    } catch (_) {
      // Usuário anônimo pode não ter documento de perfil criado ainda
    }

    final markersSnap = await _firestore
        .collection('map_markers')
        .where('userId', isEqualTo: user.uid)
        .get();

    final occurrences = markersSnap.docs.map((doc) {
      final raw = _serializeFirestoreValue(doc.data()) as Map<String, dynamic>;
      return {'id': doc.id, ...raw};
    }).toList();

    final payload = {
      'app': 'AlertZone',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'account': {
        'uid': user.uid,
        'isAnonymous': user.isAnonymous,
        'displayName': user.displayName,
        'email': user.email,
      },
      'profile': profileData,
      'occurrencesCount': occurrences.length,
      'occurrences': occurrences,
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Remove todas as ocorrências, o perfil no Firestore e exclui a conta no Firebase Auth.
  Future<AuthResult> deleteAccountAndAllData() async {
    final user = _auth.currentUser;
    if (user == null) {
      return const AuthResult(errorMessage: 'Nenhum usuário autenticado.');
    }

    try {
      final uid = user.uid;

      // 1. Apaga todas as ocorrências do usuário em lotes
      final markersSnap = await _firestore
          .collection('map_markers')
          .where('userId', isEqualTo: uid)
          .get();

      if (markersSnap.docs.isNotEmpty) {
        WriteBatch batch = _firestore.batch();
        int count = 0;
        for (final doc in markersSnap.docs) {
          batch.delete(doc.reference);
          count++;
          if (count % 400 == 0) {
            await batch.commit();
            batch = _firestore.batch();
          }
        }
        await batch.commit();
      }

      // 2. Apaga documento de perfil no Firestore (se existir)
      try {
        await _firestore.collection('users').doc(uid).delete();
      } catch (_) {}

      // 3. Exclui a conta no Firebase Auth
      await user.delete();

      await signOut();
      return const AuthResult();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return const AuthResult(
          errorMessage:
              'Por segurança, faça logout e entre novamente antes de excluir sua conta permanentemente.',
        );
      }
      return AuthResult(errorMessage: _mapFirebaseAuthError(e));
    } catch (e) {
      return AuthResult(
        errorMessage: 'Erro ao excluir conta e dados: $e',
      );
    }
  }

  Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        await _googleSignIn.signOut();
      }
    } catch (_) {
    }
    await _auth.signOut();
  }
}