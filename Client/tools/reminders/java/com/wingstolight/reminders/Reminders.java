package com.wingstolight.reminders;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.provider.Settings;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Lời nhắc đặt ngay trên máy. Được gọi từ scripts/core/phone_alarms.gd; không gửi gì ra ngoài. */
public final class Reminders {
    static final String TEXT = "text", LINK = "link", CHANNEL_NAME = "channel", SLOT = "slot";
    /** Mỗi lời nhắc một ngăn, để lần sau gỡ được đúng những cái đã đặt. */
    private static final int SLOTS = 16;

    private Reminders() {}

    /** Bỏ mọi lời nhắc cũ, kể cả cái đang hiện, rồi đặt danh sách mới. */
    public static void replace(Activity game, String channelName, String list) throws JSONException {
        AlarmManager clock = game.getSystemService(AlarmManager.class);
        for (int slot = 0; slot < SLOTS; slot++) clock.cancel(pending(game, slot, new Intent()));
        game.getSystemService(NotificationManager.class).cancelAll();
        JSONArray reminders = new JSONArray(list);
        for (int slot = 0; slot < Math.min(SLOTS, reminders.length()); slot++) {
            JSONObject reminder = reminders.getJSONObject(slot);
            Intent words = new Intent().putExtra(TEXT, reminder.getString("text")).putExtra(LINK, reminder.getString("link"))
                .putExtra(CHANNEL_NAME, channelName).putExtra(SLOT, slot);
            // Không cần đúng từng phút nên không xin quyền báo thức chính xác; Android tự chọn lúc đỡ tốn pin.
            clock.set(AlarmManager.RTC_WAKEUP, reminder.getLong("at"), pending(game, slot, words));
        }
    }

    private static PendingIntent pending(Context context, int slot, Intent words) {
        return PendingIntent.getBroadcast(context, slot, words.setClass(context, ReminderReceiver.class),
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    public static boolean isAllowed(Activity game) {
        return game.getSystemService(NotificationManager.class).areNotificationsEnabled();
    }

    public static boolean canAsk(Activity game) {
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
            && game.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED;
    }

    public static void ask(Activity game) {
        if (canAsk(game)) game.requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, 0);
    }

    public static void openSettings(Activity game) {
        game.startActivity(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, game.getPackageName()));
    }

    public static String takeLink(Activity game) {
        Intent intent = game.getIntent();
        String link = intent == null ? null : intent.getStringExtra(LINK);
        if (link == null) return "";
        intent.removeExtra(LINK);
        return link;
    }
}
