package org.pocketworkstation.pckeyboard;

import java.util.HashSet;
import java.util.Set;

import android.app.backup.BackupManager;
import android.content.Context;
import android.content.SharedPreferences;

/**
 * Remembers the keyboard mode (4-row, compact or full) that the user switched to
 * while typing in an app, separately for each screen class. The app is the package
 * that owns the text field, which the system reports in EditorInfo.packageName.
 */
final class AppKeyboardModes {
    /** Nothing is remembered: the keyboard mode from the settings applies. */
    static final int NONE = -1;

    static final String PREFS_NAME = "app_keyboard_modes";

    private static final int MAX_MODE = 2;

    private AppKeyboardModes() {
    }

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    // Package names don't contain a slash.
    private static String key(String packageName, int screenClass) {
        return packageName + "/" + screenClass;
    }

    /** The mode remembered for the app on that screen class, or NONE. */
    static int get(Context context, String packageName, int screenClass) {
        final int mode = prefs(context).getInt(key(packageName, screenClass), NONE);
        return (mode >= 0 && mode <= MAX_MODE) ? mode : NONE;
    }

    /** Remembers the mode for the app on that screen class. NONE forgets it. */
    static void set(Context context, String packageName, int screenClass, int mode) {
        final SharedPreferences.Editor editor = prefs(context).edit();
        if (mode == NONE) {
            editor.remove(key(packageName, screenClass));
        } else {
            editor.putInt(key(packageName, screenClass), mode);
        }
        editor.apply();
        new BackupManager(context).dataChanged();
    }

    /** The number of apps that have a remembered mode. */
    static int countApps(Context context) {
        final Set<String> apps = new HashSet<String>();
        for (String key : prefs(context).getAll().keySet()) {
            final int slash = key.lastIndexOf('/');
            apps.add(slash < 0 ? key : key.substring(0, slash));
        }
        return apps.size();
    }

    /** Forgets the modes of all apps. */
    static void clear(Context context) {
        prefs(context).edit().clear().apply();
        new BackupManager(context).dataChanged();
    }
}
