package com.example.salat_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class SalatWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val views = RemoteViews(context.packageName, R.layout.salat_widget_layout)

        val prayerName = widgetData.getString("prayer_name", "--")
        val prayerTime = widgetData.getString("prayer_time", "--:--")
        val countdown = widgetData.getString("countdown", "")

        views.setTextViewText(R.id.widget_prayer_name, prayerName)
        views.setTextViewText(R.id.widget_prayer_time, prayerTime)
        views.setTextViewText(R.id.widget_countdown, countdown)

        appWidgetManager.updateAppWidget(appWidgetIds, views)
    }
}
