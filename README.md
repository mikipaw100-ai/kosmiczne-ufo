# Kosmiczne UFO

Kosmiczna strzelanka 3D: lecisz swoim UFO z minigunami i bronisz się przed falami kosmitów na skuterach i ślizgaczach. Uważaj na meteoryty: wpadają i w Ciebie, i w kosmitów!

![Walka z kosmitami](zrzuty/walka.jpg)

## Zagraj

**Windows** (przez Godota, bez instalatora):

1. Pobierz [Godot 4.8 dla Windows](https://godotengine.org/download/windows/) (wersja zwykła, bez .NET) i rozpakuj.
2. Pobierz [projekt gry (ZIP)](https://github.com/mikipaw100-ai/kosmiczne-ufo/archive/refs/heads/main.zip) i rozpakuj: prawy przycisk, **Wyodrębnij wszystkie**.
3. Uruchom Godota, kliknij **Importuj** i wskaż plik `project.godot` z rozpakowanego folderu.
4. Poczekaj, aż wczytają się modele, i naciśnij **F5**.

**Windows z instalatorem:** [KosmiczneUFO_Instalator.exe](https://github.com/mikipaw100-ai/kosmiczne-ufo/raw/main/pobierz/KosmiczneUFO_Instalator.exe) (47 MB). Nie ma podpisu cyfrowego, więc Defender może go zablokować. Wtedy zagraj przez Godota, tak jak wyżej.

**Linux:** pobierz [KosmiczneUFO_Linux.zip](https://github.com/mikipaw100-ai/kosmiczne-ufo/raw/main/pobierz/KosmiczneUFO_Linux.zip) (50 MB), rozpakuj i uruchom `KosmiczneUFO.x86_64`.

## Sterowanie

| Co | Mysz i klawiatura | Pad Xbox |
|---|---|---|
| Celowanie | Mysz | Prawa gałka |
| Lot | WASD | Lewa gałka |
| Góra / dół | Spacja / Ctrl | A / B |
| Dopalacz | Shift | LB |
| Ogień | Lewy przycisk | RB |
| Pauza | Esc | Start |

## Jak otworzyć projekt

1. Pobierz [Godot 4.8](https://godotengine.org/download).
2. W menedżerze projektów wybierz **Importuj** i wskaż plik `project.godot`.
3. Naciśnij F5, żeby zagrać.

## Co jest w środku

- `sceny/`: statek, kosmici, meteoryty, planety i cała gra
- `skrypty/`: lot, strzelanie, fale kosmitów, meteoryty, wybuchy
- `shadery/`: niebo, planety, osłona, płomienie
- `modele/`: modele 3D zrobione w Blenderze
- `dzwieki/`: dźwięki
- `blender/`: pociski kosmitów, meteoryt i statek-baza (jeszcze nie w grze) do edycji w Blenderze
- `pobierz/`: gotowa gra na Windows i Linux
- `instalator/`: skrypt instalatora na Windows (NSIS)

![Kosmici z bliska](zrzuty/kosmici.jpg)

![Meteoryty](zrzuty/meteoryty.jpg)
