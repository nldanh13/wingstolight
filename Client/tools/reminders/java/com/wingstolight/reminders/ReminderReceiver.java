package com.wingstolight.reminders;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Tới giờ thì hiện một lời nhắc. Chạm vào thì mở game. */
public final class ReminderReceiver extends BroadcastReceiver {
    private static final String CHANNEL = "island";

    @Override
    public void onReceive(Context context, Intent words) {
        NotificationManager board = context.getSystemService(NotificationManager.class);
        Intent open = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
        String text = words.getStringExtra(Reminders.TEXT);
        if (open == null || text == null || !board.areNotificationsEnabled()) return;
        int slot = words.getIntExtra(Reminders.SLOT, 0);
        open.putExtra(Reminders.LINK, words.getStringExtra(Reminders.LINK));
        board.createNotificationChannel(new NotificationChannel(CHANNEL, words.getStringExtra(Reminders.CHANNEL_NAME), NotificationManager.IMPORTANCE_DEFAULT));
        board.notify(slot, new Notification.Builder(context, CHANNEL)
            .setSmallIcon(context.getResources().getIdentifier("ic_reminder", "drawable", context.getPackageName()))
            .setContentTitle(context.getApplicationInfo().loadLabel(context.getPackageManager()))
            .setContentText(text)
            .setStyle(new Notification.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setContentIntent(PendingIntent.getActivity(context, slot, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE))
            .build());
    }
}
