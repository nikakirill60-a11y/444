"""Build three reproducible, self-contained OptiFine 1.12.2 shader packs."""
from pathlib import Path
import hashlib
import json
import zipfile
ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path(__file__).parent
OUT = ROOT / 'downloads/metro-atmosphere/v2'
PROFILES = ('Lite', 'Normal', 'Ultra')
README = '''MinETRO Atmosphere v2 — {profile}
Оригинальный шейдерпак с атмосферой, вдохновлённой Metro Exodus.
Не официальный продукт Metro/4A Games, не использует ресурсы этой игры.

Установка: Minecraft Java 1.12.2 + совместимый OptiFine (целевой: HD U G5).
Скопируйте ZIP целиком, НЕ распаковывая, в папку shaderpacks вашего экземпляра
Minecraft. Настройки → Настройки графики → Шейдеры → выберите этот ZIP.
Forge сам по себе шейдерпаки не загружает. OptiFine в архив не включён.
Не кладите ZIP в mods или resourcepacks. Перезапуск лаунчера не устанавливает пак.

Lite: холодная цветокоррекция, дымка, подъём тёмных деталей, виньетка,
статический дизеринг против полос; без bloom/AO/лучей/резкости.
Normal: то же + экранное затемнение стыков (6 проб), bloom (12 проб),
мягкая резкость и экранные солнечные лучи (12 проб).
Ultra: AO 12 проб, bloom 32, лучи 24, отключаемое зерно.
В v2 лучи отключены ночью, под водой и в Нижнем мире/Крае. Они требуют
солнца в кадре и открытого неба, ослабляются дождём. Это эффект по глубине
экрана: возможны утечки у листвы/облаков, нет света от объектов вне кадра.
При артефактах выключите SUN_SHAFTS. Это НЕ настоящие объёмные лучи.
Ultra — дороже по числу выборок, а НЕ гарантия лучшего FPS или RTX-качества.
Это атмосферный постпроцесс: нет динамических теней, GI, RTX, PBR,
объёмных лучей, нового неба или отражений. Прозрачные объекты используют
ванильный depth buffer; возможны ореолы у листвы/воды и контуров.
Общие эффекты сдвигают и цвета интерфейсов, нарисованных модами в 3D.

В настройках шейдера: ATMOSPHERE — дымка, SATURATION — насыщенность,
VIGNETTE — края, EXPOSURE — яркость, SHADOW_LIFT — детали в тенях;
Normal/Ultra: BLOOM_STRENGTH — свечение, AO_STRENGTH — сила затемнения,
SUN_SHAFTS — экранные лучи, SHARPNESS — резкость; Ultra: GRAIN — зерно.
У каждого эффекта есть 0.0 для отключения. Дизеринг статический, в отличие
от слабого анимированного зерна Ultra. Если туннели темны, EXPOSURE 1.15/1.30, VIGNETTE 0.0.
Вода/лава сохраняют ванильный туман. При проблемах выберите OFF или Lite.
Fast Render и сглаживание OptiFine могут конфликтовать с шейдерами: выключите.

Тестовый выпуск. Работа в Minecraft, визуальное совпадение, совместимость
с модовым рендерером и FPS на вашем GPU НЕ проверены. GLSL проверяется
отдельно, это не заменяет запуск в игре. Нет автоустановки/автообновления.
Пришлите GPU, версию OptiFine, скриншот и latest.log, если есть артефакты.

Исходный код: MIT, см. LICENSE.txt.
'''
LICENSE = '''MIT License

Copyright (c) 2026 MinETRO contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:
The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
'''
def archive(path, files):
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        for name, data in sorted(files.items()):
            info = zipfile.ZipInfo(name, (2026, 10, 30, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            z.writestr(info, data.encode('utf-8') if isinstance(data, str) else data)
def build():
    OUT.mkdir(parents=True, exist_ok=True)
    paths = []
    for quality, profile in enumerate(PROFILES):
        options = 'EXPOSURE ATMOSPHERE SATURATION VIGNETTE SHADOW_LIFT'
        if quality: options += ' BLOOM_STRENGTH AO_STRENGTH SUN_SHAFTS SHARPNESS'
        if quality == 2: options += ' GRAIN'
        files = {
            'shaders/final.vsh': (SOURCE / 'shaders/final.vsh').read_text(),
            'shaders/final.fsh': (SOURCE / 'shaders/final.fsh').read_text().replace('@QUALITY@', str(quality)).replace('@OVERWORLD@', '1'),
            'shaders/shaders.properties': 'screen=' + options + '\nsliders=' + options + '\n',
            'README_RU.txt': README.format(profile=profile),
            'LICENSE.txt': LICENSE,
        }
        # Explicit dimension variants prevent sun streaks leaking into Nether/End.
        for dimension in ('world-1', 'world1'):
            files[f'shaders/{dimension}/final.vsh'] = files['shaders/final.vsh']
            files[f'shaders/{dimension}/final.fsh'] = files['shaders/final.fsh'].replace('#define OVERWORLD 1', '#define OVERWORLD 0')
        labels = {
            'EXPOSURE': ('Яркость', 'Exposure'),
            'ATMOSPHERE': ('Атмосферная дымка', 'Atmospheric haze'),
            'SATURATION': ('Насыщенность', 'Saturation'),
            'VIGNETTE': ('Затемнение краёв', 'Vignette'),
            'SHADOW_LIFT': ('Детали в тенях', 'Shadow detail lift'),
            'BLOOM_STRENGTH': ('Свечение', 'Bloom strength'),
            'AO_STRENGTH': ('Затемнение стыков', 'Screen-space obscurance'),
            'SUN_SHAFTS': ('Экранные солнечные лучи', 'Screen-space sun shafts'),
            'SHARPNESS': ('Резкость', 'Sharpening'),
            'GRAIN': ('Плёночное зерно', 'Film grain'),
        }
        for language, index in [('ru_ru', 0), ('en_us', 1)]:
            files[f'shaders/lang/{language}.lang'] = '\n'.join(
                f'option.{key}={labels[key][index]}' for key in options.split()) + '\n'
        path = OUT / f'MinETRO_Atmosphere_{profile}_v2.zip'
        archive(path, files)
        paths.append(path)
    hashes = {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
    (OUT / 'SHA256SUMS.json').write_text(json.dumps(hashes, indent=2) + '\n')
    archive(OUT / 'MinETRO_Atmosphere_All_v2.zip', {
        **{p.name: p.read_bytes() for p in paths},
        'README_RU.txt': README.format(profile='Lite / Normal / Ultra'),
        'SHA256SUMS.json': json.dumps(hashes, indent=2) + '\n',
    })
    return paths
if __name__ == '__main__':
    for p in build(): print(p.relative_to(ROOT))
