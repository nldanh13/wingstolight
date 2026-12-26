// Đóng phần nhắc việc trên Android (java/, res/) thành thư viện .aar. Được gọi từ build-android.mjs, chỉ dùng JDK và Android SDK có sẵn.
import { spawnSync } from 'node:child_process';
import { copyFileSync, cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const source = fileURLToPath(new URL('.', import.meta.url));
const PLATFORM = 'platforms/android-36/android.jar';

export function buildReminders(output, env = process.env) {
  const platform = join(env.ANDROID_HOME, PLATFORM);
  if (!existsSync(platform)) throw Error(`Thiếu ${PLATFORM}. Cài bằng: sdkmanager "platforms;android-36"`);
  const run = (tool, ...args) => {
    const done = spawnSync(join(env.JAVA_HOME, 'bin', tool), args, { env, stdio: 'inherit' });
    if (done.error) throw done.error;
    if (done.status !== 0) throw Error(`${tool} dừng với mã ${done.status}`);
  };
  const work = mkdtempSync(join(tmpdir(), 'wings-reminders-'));
  try {
    const classes = join(work, 'classes'), library = join(work, 'aar'), java = join(source, 'java');
    mkdirSync(library, { recursive: true });
    const files = readdirSync(java, { recursive: true }).filter(name => name.endsWith('.java')).map(name => join(java, name));
    run('javac', '--release', '11', '-encoding', 'UTF-8', '-classpath', platform, '-d', classes, ...files);
    run('jar', '--create', '--no-manifest', '--file', join(library, 'classes.jar'), '-C', classes, '.');
    for (const name of ['AndroidManifest.xml', 'proguard.txt']) copyFileSync(join(source, name), join(library, name));
    cpSync(join(source, 'res'), join(library, 'res'), { recursive: true });
    writeFileSync(join(library, 'R.txt'), 'int drawable ic_reminder 0x0\n');
    mkdirSync(dirname(output), { recursive: true });
    rmSync(output, { force: true });
    run('jar', '--create', '--no-manifest', '--file', output, '-C', library, '.');
  } finally {
    rmSync(work, { recursive: true, force: true });
  }
}
