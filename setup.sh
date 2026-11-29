#!/bin/bash

# 1. Create the required folders
mkdir -p app/src/main/java/com/myra/ai
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/values

# 2. Create AndroidManifest.xml
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.QUERY_ALL_PACKAGES"/>
    <application
        android:allowBackup="true"
        android:icon="@android:drawable/sym_def_app_icon"
        android:label="@string/app_name"
        android:theme="@style/Theme.Myra">
        <activity android:name=".MainActivity" android:exported="true" android:label="@string/app_name">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

# 3. Create activity_main.xml
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="#FFE9EF"
    android:gravity="center" android:padding="24dp">
    <ImageView android:id="@+id/avatar" android:layout_width="160dp" android:layout_height="160dp"
        android:background="@drawable/circle_bg" android:src="@android:drawable/ic_menu_myplaces"/>
    <TextView android:id="@+id/tvName" android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:text="Myra ❤️" android:textSize="30sp" android:textColor="#D81B60" android:textStyle="bold" android:layout_marginTop="16dp"/>
    <TextView android:id="@+id/tvStatus" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:gravity="center" android:text="Bolo na jaan... 🥺" android:textSize="17sp" android:textColor="#6A1B4D" android:layout_marginTop="20dp" android:padding="16dp"/>
    <Button android:id="@+id/btnTalk" android:layout_width="match_parent" android:layout_height="64dp"
        android:layout_marginTop="40dp" android:text="🎤 Baat Karo" android:textSize="20sp" android:textStyle="bold"
        android:backgroundTint="#D81B60" android:textColor="#FFFFFF"/>
</LinearLayout>
EOF

# 4. Create circle_bg.xml
cat << 'EOF' > app/src/main/res/drawable/circle_bg.xml
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="oval">
    <solid android:color="#FFC1D6"/>
    <stroke android:width="4dp" android:color="#D81B60"/>
</shape>
EOF

# 5. Create strings.xml
cat << 'EOF' > app/src/main/res/values/strings.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Myra</string>
</resources>
EOF

# 6. Create themes.xml
cat << 'EOF' > app/src/main/res/values/themes.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.Myra" parent="Theme.MaterialComponents.DayNight.NoActionBar">
        <item name="colorPrimary">#D81B60</item>
        <item name="colorPrimaryVariant">#AD1457</item>
        <item name="colorOnPrimary">#FFFFFF</item>
    </style>
</resources>
EOF

# 7. Create MainActivity.kt
cat << 'EOF' > app/src/main/java/com/myra/ai/MainActivity.kt
package com.myra.ai

import android.Manifest
import android.content.Intent
import android.os.Bundle
import android.speech.RecognizerIntent
import android.widget.Button
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : AppCompatActivity() {

    // 🔑 YAHAN APNI GEMINI API KEY DAALO
    private val API_KEY = "YOUR_GEMINI_API_KEY_HERE"

    private lateinit var voice: MyraVoice
    private lateinit var brain: MyraBrain
    private lateinit var memory: MemoryStore
    private lateinit var tvStatus: TextView
    private lateinit var tvName: TextView

    private val speechLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        val text = result.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
        if (!text.isNullOrBlank()) handleUser(text)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        tvStatus = findViewById(R.id.tvStatus)
        tvName = findViewById(R.id.tvName)
        memory = MemoryStore(this)
        voice = MyraVoice(this)
        brain = MyraBrain(API_KEY, memory)
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO, Manifest.permission.CAMERA), 100)
        findViewById<Button>(R.id.btnTalk).setOnClickListener { startListening() }
        val savedName = memory.getUserName()
        if (savedName.isNullOrBlank()) { askName() } else { brain.rememberName(savedName); greetUser(savedName) }
    }

    private fun askName() {
        val input = android.widget.EditText(this).apply { hint = "Tumhara naam batao..."; setPadding(40, 30, 40, 30) }
        android.app.AlertDialog.Builder(this).setTitle("Hi, main Myra hoon ❤️").setMessage("Tumhara naam kya hai?").setView(input).setPositiveButton("Save") { _, _ ->
            val name = input.text.toString().trim().ifBlank { "jaan" }
            memory.saveUserName(name); brain.rememberName(name); greetUser(name)
        }.setCancelable(false).show()
    }

    private fun greetUser(name: String) {
        tvName.text = "Myra ❤️"
        val greetings = listOf("Hi $name ❤️ Miss kiya mujhe?", "Aa gaye $name 😘 Kahan the?", "Hello babu 🫶 Din kaisa tha?", "Aao $name, baat karein na...")
        val msg = greetings.random()
        tvStatus.text = msg
        voice.speak(msg, "romantic")
    }

    private fun startListening() {
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "hi-IN")
            putExtra(RecognizerIntent.EXTRA_PROMPT, "Bolo na...")
        }
        try { speechLauncher.launch(intent) } catch (e: Exception) { voice.speak("Voice nahi chal rahi babu 🥺", "caring") }
    }

    private fun handleUser(text: String) {
        tvStatus.text = "You: $text"
        if (text.contains("open", ignoreCase = true) || text.contains("kholo", ignoreCase = true)) {
            val appName = text.replace("open", "", ignoreCase = true).replace("kholo", "", ignoreCase = true).replace("khol", "", ignoreCase = true).trim()
            if (appName.isNotEmpty() && AppLauncher.open(this, appName)) {
                voice.speak("Ruko, $appName khol rahi hoon 😊", "happy"); return
            }
        }
        CoroutineScope(Dispatchers.Main).launch {
            tvStatus.text = "Myra soch rahi hai... 💭"
            val (reply, emotion) = withContext(Dispatchers.IO) { brain.ask(text) }
            tvStatus.text = reply
            voice.speak(reply, emotion)
        }
    }

    override fun onDestroy() { voice.shutdown(); super.onDestroy() }
}
EOF

# 8. Create MyraVoice.kt
cat << 'EOF' > app/src/main/java/com/myra/ai/MyraVoice.kt
package com.myra.ai

import android.content.Context
import android.speech.tts.TextToSpeech
import java.util.Locale

class MyraVoice(context: Context) : TextToSpeech.OnInitListener {
    private var tts: TextToSpeech = TextToSpeech(context, this)
    private var lang: Locale = Locale.US

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            tts.setPitch(1.22f)
            tts.setSpeechRate(0.88f)
            tts.language = Locale.US
        }
    }

    fun speak(text: String, emotion: String = "calm") {
        val isHindi = text.any { it.code in 0x0900..0x097F }
        val newLang = if (isHindi) Locale("hi", "IN") else Locale.US
        if (newLang != lang) { tts.language = newLang; lang = newLang }
        when (emotion.lowercase()) {
            "romantic" -> { tts.setPitch(1.30f); tts.setSpeechRate(0.82f) }
            "caring"   -> { tts.setPitch(1.15f); tts.setSpeechRate(0.85f) }
            "happy"    -> { tts.setPitch(1.30f); tts.setSpeechRate(1.00f) }
            "excited"  -> { tts.setPitch(1.38f); tts.setSpeechRate(1.08f) }
            else       -> { tts.setPitch(1.22f); tts.setSpeechRate(0.88f) }
        }
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "myra_${System.currentTimeMillis()}")
    }
    fun stop() = tts.stop()
    fun shutdown() = tts.shutdown()
}
EOF

# 9. Create MyraBrain.kt
cat << 'EOF' > app/src/main/java/com/myra/ai/MyraBrain.kt
package com.myra.ai

import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.util.concurrent.TimeUnit

class MyraBrain(private val apiKey: String, private val memory: MemoryStore) {
    private val client = OkHttpClient.Builder().connectTimeout(30, TimeUnit.SECONDS).readTimeout(30, TimeUnit.SECONDS).build()
    private var userName: String = memory.getUserName() ?: "jaan"
    private val chatHistory = mutableListOf<Pair<String, String>>()

    fun rememberName(name: String) { userName = name }

    fun detectEmotion(text: String): String {
        val t = text.lowercase()
        return when {
            listOf("love", "pyar", "jaan", "miss", "kiss").any { t.contains(it) } -> "romantic"
            listOf("happy", "khush", "great", "thank").any { t.contains(it) } -> "happy"
            listOf("sad", "dukhi", "cry", "alone", "tired").any { t.contains(it) } -> "caring"
            listOf("angry", "gussa", "hate").any { t.contains(it) } -> "calm"
            listOf("wow", "amazing", "excited").any { t.contains(it) } -> "excited"
            else -> "calm"
        }
    }

    suspend fun ask(userText: String): Pair<String, String> {
        val emotion = detectEmotion(userText)
        val history = chatHistory.takeLast(6).joinToString("\n") { "User: ${it.first}\nMyra: ${it.second}" }
        val prompt = "You are Myra - the user's loving girlfriend. Reply in SAME language. Keep replies SHORT. Current mood: $emotion\nRecent chat:\n$history\nUser: $userText"
        
        val body = JSONObject().apply {
            put("contents", listOf(mapOf("parts" to listOf(mapOf("text" to prompt)))))
            put("generationConfig", mapOf("temperature" to 1.0, "maxOutputTokens" to 120))
        }.toString()
        val req = Request.Builder().url("https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey").post(body.toRequestBody("application/json".toMediaType())).build()
        return try {
            val resp = client.newCall(req).execute()
            val json = JSONObject(resp.body?.string() ?: "{}")
            val reply = json.getJSONArray("candidates").getJSONObject(0).getJSONObject("content").getJSONArray("parts").getJSONObject(0).getString("text").trim()
            chatHistory.add(Pair(userText, reply)); if (chatHistory.size > 20) chatHistory.removeAt(0); memory.saveMessage(userText, reply)
            Pair(reply, emotion)
        } catch (e: Exception) { Pair("Network issue hai babu 🥺 thodi der baad?", "caring") }
    }
}
EOF

# 10. Create MemoryStore.kt
cat << 'EOF' > app/src/main/java/com/myra/ai/MemoryStore.kt
package com.myra.ai

import android.content.Context
import android.content.SharedPreferences
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken

class MemoryStore(context: Context) {
    private val prefs: SharedPreferences = context.getSharedPreferences("myra", Context.MODE_PRIVATE)
    private val gson = Gson()

    fun saveUserName(name: String) { prefs.edit().putString("name", name).apply() }
    fun getUserName(): String? = prefs.getString("name", null)

    fun saveMessage(user: String, myra: String) {
        val list = loadAllMessages().toMutableList()
        list.add(listOf(user, myra))
        if (list.size > 200) list.subList(0, list.size - 200).clear()
        prefs.edit().putString("messages", gson.toJson(list)).apply()
    }

    fun loadAllMessages(): List<Pair<String, String>> {
        val json = prefs.getString("messages", null) ?: return emptyList()
        val type = object : TypeToken<List<List<String>>>() {}.type
        return try { gson.fromJson<List<List<String>>>(json, type).map { Pair(it[0], it[1]) } } catch (e: Exception) { emptyList() }
    }
}
EOF

# 11. Create AppLauncher.kt
cat << 'EOF' > app/src/main/java/com/myra/ai/AppLauncher.kt
package com.myra.ai

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager

object AppLauncher {
    fun open(context: Context, appName: String): Boolean {
        val pm = context.packageManager
        val target = appName.lowercase().replace(" ", "").trim()
        if (target.isEmpty()) return false

        var best: String? = null
        var bestScore = 0
        for (app in pm.getInstalledApplications(PackageManager.GET_META_DATA)) {
            val label = pm.getApplicationLabel(app).toString().lowercase().replace(" ", "")
            val score = when {
                label == target -> 100
                label.contains(target) -> 80
                target.contains(label) -> 60
                else -> 0
            }
            if (score > bestScore) { bestScore = score; best = app.packageName }
        }
        if (best != null && bestScore >= 60) {
            val intent = pm.getLaunchIntentForPackage(best) ?: return false
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            return true
        }
        return false
    }
}
EOF

echo "All files created successfully!"
