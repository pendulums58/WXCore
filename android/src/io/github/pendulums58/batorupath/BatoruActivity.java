package io.github.pendulums58.batorupath;

import android.content.pm.PackageInfo;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.WindowInsets;
import android.view.WindowManager;

import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

import org.libsdl.app.SDLActivity;

public class BatoruActivity extends SDLActivity {
    // SDL은 libmain.so에 정적으로 들어 있다(따로 불러올 libSDL3.so가 없다)
    @Override
    protected String[] getLibraries() {
        return new String[] { "main" };
    }

    // 네이티브 코드를 불러오기 전에 끝내야 한다: 프레임은 정적 초기화에서 이미 화면 문구(lang/)를 읽는다
    @Override
    protected void onCreate(Bundle state) {
        try {
            prepare();
        } catch (Exception e) {
            Log.e("BatoruPath", "데이터 준비 실패", e);
        }
        super.onCreate(state);
        // 키보드 높이를 네이티브에 알린다: 입력 칸이 가려지면 프레임이 화면을 올려 그린다(frame/main.cpp의 lift).
        // 안드로이드 10까지는 높이를 알 수 없어 시스템이 창을 밀게 둔다
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING);
            getWindow().getDecorView().setOnApplyWindowInsetsListener((v, insets) -> {
                onKeyboard(insets.getInsets(WindowInsets.Type.ime()).bottom);
                return v.onApplyWindowInsets(insets);
            });
        }
    }

    private static native void onKeyboard(int height);

    private void prepare() throws Exception {
        // 데이터 폴더: 앱 전용 외부 저장소(Android/data/<패키지>/files. 파일 앱·USB로 덱·오리카를 넣을 수 있다).
        // 네이티브는 같은 경로를 직접 구한다(data/card_db.cpp data_dir())
        File dir = getExternalFilesDir(null);

        // assets/data.zip(tools/android_build.ps1이 만든다)을 APK를 새로 깔 때마다 데이터 폴더에 푼다
        PackageInfo info = getPackageManager().getPackageInfo(getPackageName(), 0);
        String want = info.versionName + ":" + info.lastUpdateTime;
        File mark = new File(dir, ".data_version");
        if (mark.exists() && want.equals(new String(Files.readAllBytes(mark.toPath())))) return;
        String root = dir.getCanonicalPath() + File.separator;
        byte[] buf = new byte[65536];
        try (ZipInputStream zip = new ZipInputStream(getAssets().open("data.zip"))) {
            for (ZipEntry e; (e = zip.getNextEntry()) != null;) {
                String name = e.getName().replace('\\', '/');  // Windows에서 만든 zip은 구분자가 역슬래시다
                File out = new File(dir, name);
                if (!out.getCanonicalPath().startsWith(root)) continue;  // 폴더 밖을 가리키는 항목
                if (name.endsWith("/")) {
                    out.mkdirs();
                    continue;
                }
                out.getParentFile().mkdirs();
                try (OutputStream o = new FileOutputStream(out)) {
                    for (int n; (n = zip.read(buf)) > 0;) o.write(buf, 0, n);
                }
            }
        }
        Files.write(mark.toPath(), want.getBytes());
    }
}
