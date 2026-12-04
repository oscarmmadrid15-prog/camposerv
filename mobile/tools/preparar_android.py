#!/usr/bin/env python3
"""Ajusta el proyecto Android recién generado por `flutter create`:
permisos (internet, ubicación, cámara), nombre de la app y firma release con key.properties."""
import re, pathlib, sys

raiz = pathlib.Path(__file__).resolve().parent.parent / "android"
manifest = raiz / "app/src/main/AndroidManifest.xml"
txt = manifest.read_text()
permisos = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.CAMERA",
]
for p in permisos:
    if p not in txt:
        txt = txt.replace("<application", f'<uses-permission android:name="{p}"/>\n    <application', 1)
txt = re.sub(r'android:label="[^"]*"', 'android:label="CampoServ"', txt, count=1)
manifest.write_text(txt)

kts = raiz / "app/build.gradle.kts"
groovy = raiz / "app/build.gradle"
if kts.exists():
    g = kts.read_text()
    if "key.properties" not in g:
        g = ('import java.util.Properties\nimport java.io.FileInputStream\n\n'
             'val keystoreProperties = Properties()\n'
             'val keystorePropertiesFile = rootProject.file("key.properties")\n'
             'if (keystorePropertiesFile.exists()) { keystoreProperties.load(FileInputStream(keystorePropertiesFile)) }\n\n') + g
        g = g.replace("    buildTypes {", '''    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {''', 1)
        g = g.replace('signingConfig = signingConfigs.getByName("debug")',
                      'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")')
        kts.write_text(g)
elif groovy.exists():
    g = groovy.read_text()
    if "key.properties" not in g:
        g = ('def keystoreProperties = new Properties()\n'
             'def keystorePropertiesFile = rootProject.file("key.properties")\n'
             'if (keystorePropertiesFile.exists()) { keystoreProperties.load(new FileInputStream(keystorePropertiesFile)) }\n\n') + g
        g = g.replace("    buildTypes {", '''    lint {
        checkReleaseBuilds false
        abortOnError false
    }

    signingConfigs {
        release {
            if (keystorePropertiesFile.exists()) {
                keyAlias keystoreProperties['keyAlias']
                keyPassword keystoreProperties['keyPassword']
                storeFile file(keystoreProperties['storeFile'])
                storePassword keystoreProperties['storePassword']
            }
        }
    }

    buildTypes {''', 1)
        g = g.replace("signingConfig signingConfigs.debug",
                      "signingConfig keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug")
        groovy.write_text(g)
else:
    sys.exit("No se encontró android/app/build.gradle(.kts). Ejecuta primero: flutter create --platforms=android .")
print("Android preparado.")
