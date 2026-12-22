/*
 * Licensed under the Apache License, Version 2.0 (the "License"); you may not
 * use this file except in compliance with the License. You may obtain a copy of
 * the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
 * WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the
 * License for the specific language governing permissions and limitations under
 * the License.
 */

package org.pocketworkstation.pckeyboard;

import android.content.Context;
import android.inputmethodservice.InputMethodService;
import android.os.Build;
import android.os.IBinder;
import android.util.Log;
import android.view.inputmethod.InputMethodInfo;
import android.view.inputmethod.InputMethodManager;
import android.view.inputmethod.InputMethodSubtype;

import java.util.List;

/**
 * Starts voice typing by handing over to an installed voice input method
 * (an enabled IME that has a subtype with mode "voice", such as Google voice
 * typing). The voice IME switches back to this keyboard when it's done.
 *
 * This replaces the old closed-source voiceimeutils.jar, which only knew
 * about the 2011 era Google voice search package.
 */
class VoiceRecognitionTrigger {
    private static final String TAG = "PCKeyboard/Voice";
    private static final String SUBTYPE_MODE_VOICE = "voice";

    private final InputMethodService mService;
    private final InputMethodManager mImm;

    private InputMethodInfo mVoiceIme;
    private InputMethodSubtype mVoiceSubtype;

    VoiceRecognitionTrigger(InputMethodService service) {
        mService = service;
        mImm = (InputMethodManager) service.getSystemService(Context.INPUT_METHOD_SERVICE);
        findVoiceIme();
    }

    /** Re-check the available voice input methods, they can be changed at any time. */
    void onStartInputView() {
        findVoiceIme();
    }

    boolean isInstalled() {
        return mVoiceIme != null;
    }

    private void findVoiceIme() {
        mVoiceIme = null;
        mVoiceSubtype = null;
        if (mImm == null) return;
        try {
            final String self = mService.getPackageName();
            List<InputMethodInfo> imes = mImm.getEnabledInputMethodList();
            for (InputMethodInfo imi : imes) {
                if (self.equals(imi.getPackageName())) continue;
                List<InputMethodSubtype> subtypes =
                        mImm.getEnabledInputMethodSubtypeList(imi, true);
                for (InputMethodSubtype subtype : subtypes) {
                    if (SUBTYPE_MODE_VOICE.equals(subtype.getMode())) {
                        mVoiceIme = imi;
                        mVoiceSubtype = subtype;
                        return;
                    }
                }
            }
        } catch (RuntimeException e) {
            Log.w(TAG, "Can't query voice input methods", e);
        }
    }

    @SuppressWarnings("deprecation")
    boolean startVoiceRecognition(IBinder token) {
        if (mVoiceIme == null) findVoiceIme();
        if (mVoiceIme == null) return false;
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                mService.switchInputMethod(mVoiceIme.getId(), mVoiceSubtype);
            } else {
                mImm.setInputMethodAndSubtype(token, mVoiceIme.getId(), mVoiceSubtype);
            }
            return true;
        } catch (RuntimeException e) {
            Log.w(TAG, "Can't switch to voice input method " + mVoiceIme.getId(), e);
            return false;
        }
    }
}
