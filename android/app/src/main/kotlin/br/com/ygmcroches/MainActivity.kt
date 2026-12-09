package br.com.ygmcroches

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Tela única do app (a interface é toda em Flutter/Dart). Aqui fica só o que o Flutter não faz
 * sozinho: ler a versão instalada, conferir o APK baixado e abrir o instalador do Android.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CANAL).setMethodCallHandler { chamada, resposta ->
            try {
                when (chamada.method) {
                    "versao" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        resposta.success(mapOf("versionCode" to codigoVersao(info), "versionName" to (info.versionName ?: "")))
                    }
                    "conferirApk" -> {
                        val caminho = chamada.argument<String>("caminho")!!
                        val info = packageManager.getPackageArchiveInfo(caminho, 0)
                        resposta.success(info?.let { mapOf("pacote" to it.packageName, "versionCode" to codigoVersao(it)) })
                    }
                    "podeInstalar" -> resposta.success(packageManager.canRequestPackageInstalls())
                    "abrirPermissaoInstalar" -> {
                        startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                        resposta.success(null)
                    }
                    "instalar" -> {
                        instalar(File(chamada.argument<String>("caminho")!!))
                        resposta.success(null)
                    }
                    // Dias de antecedência do lembrete salvos pela versão Kotlin do app (-1 se não houver).
                    "diasLembreteAntigo" -> resposta.success(
                        getSharedPreferences("preferencias", Context.MODE_PRIVATE).getInt("dias_lembrete", -1)
                    )
                    else -> resposta.notImplemented()
                }
            } catch (e: Exception) {
                resposta.error("erro", e.message, null)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun codigoVersao(info: android.content.pm.PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()

    /** Abre a tela do Android "Deseja atualizar este app?" (o resultado chega em [ResultadoInstalacao]). */
    private fun instalar(apk: File) {
        val instalador = packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
            setAppPackageName(packageName)
            setSize(apk.length())
        }
        val id = instalador.createSession(params)
        instalador.openSession(id).use { sessao ->
            sessao.openWrite("ygm-croches.apk", 0, apk.length()).use { saida ->
                apk.inputStream().use { it.copyTo(saida) }
                sessao.fsync(saida)
            }
            // FLAG_MUTABLE: o sistema preenche o resultado da instalação no Intent (explícito, só para o nosso receiver).
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
            val retorno = PendingIntent.getBroadcast(this, id, Intent(this, ResultadoInstalacao::class.java), flags)
            sessao.commit(retorno.intentSender)
        }
    }

    private companion object {
        const val CANAL = "br.com.ygmcroches/plataforma"
    }
}

/** Recebe o andamento da instalação: abre a confirmação do Android ou mostra o erro. */
class ResultadoInstalacao : BroadcastReceiver() {
    override fun onReceive(contexto: Context, intent: Intent) {
        when (val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirmar = if (Build.VERSION.SDK_INT >= 33) intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                else intent.getParcelableExtra(Intent.EXTRA_INTENT)
                confirmar?.let { contexto.startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            }
            PackageInstaller.STATUS_SUCCESS -> Unit // o Android reinicia o app já atualizado
            PackageInstaller.STATUS_FAILURE_ABORTED -> Unit // a usuária tocou em Cancelar
            else -> {
                val msg = when (status) {
                    PackageInstaller.STATUS_FAILURE_CONFLICT, PackageInstaller.STATUS_FAILURE_INCOMPATIBLE ->
                        "Não foi possível atualizar: o APK não tem a mesma assinatura do app instalado."
                    PackageInstaller.STATUS_FAILURE_STORAGE -> "Não foi possível atualizar: falta espaço no celular."
                    else -> "Não foi possível atualizar: " + (intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "erro $status")
                }
                Toast.makeText(contexto, msg, Toast.LENGTH_LONG).show()
            }
        }
    }
}
