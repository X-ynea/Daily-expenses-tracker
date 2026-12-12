package app.cozy.depenses_cozy

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode

/**
 * Fenêtre transparente ouverte par le widget : elle lance le point d'entrée
 * Dart `quickAddMain`, qui n'affiche que le panneau d'ajout.
 */
class QuickAddActivity : FlutterActivity() {
    override fun getDartEntrypointFunctionName(): String = "quickAddMain"

    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent
}
