package app.cozy.depenses_cozy

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * La pastille de l'écran d'accueil : le smiley du jour et un petit « + ».
 * Un tap ouvre la popup d'ajout (QuickAddActivity).
 *
 * L'app enregistre deux images (aujourd'hui, journée vide) et la date du
 * jour : après minuit, la pastille repasse sur la journée vide.
 */
class QuickAddWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val key = if (widgetData.getString("smiley_date", null) == today) {
            "smiley_today"
        } else {
            "smiley_empty"
        }
        val bitmap = widgetData.getString(key, null)
            ?.let { File(it) }
            ?.takeIf { it.exists() }
            ?.let { BitmapFactory.decodeFile(it.absolutePath) }

        val intent = Intent(context, QuickAddActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        val pending = PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.quick_add_widget)
            if (bitmap != null) {
                views.setImageViewBitmap(R.id.widget_smiley, bitmap)
            } else {
                views.setImageViewResource(R.id.widget_smiley, R.drawable.widget_smiley_default)
            }
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
