# Kosmiczne UFO

Kosmiczna strzelanka 3D: lecisz swoim UFO z minigunami i bronisz się przed falami kosmitów. Za zestrzelonych dostajesz kryształy, a w swojej bazie kupujesz za nie ulepszenia statku i rakiety samonaprowadzające. Uważaj na meteoryty: wpadają i w Ciebie, i w kosmitów!

![Walka z kosmitami](zrzuty/walka.jpg)

## Zagraj

**Windows** (przez Godota, bez instalatora):

1. Pobierz [Godot 4.8 dla Windows](https://godotengine.org/download/windows/) (wersja zwykła, bez .NET) i rozpakuj.
2. Pobierz [projekt gry (ZIP)](https://github.com/mikipaw100-ai/kosmiczne-ufo/archive/refs/heads/main.zip) i rozpakuj: prawy przycisk, **Wyodrębnij wszystkie**.
3. Uruchom Godota, kliknij **Importuj** i wskaż plik `project.godot` z rozpakowanego folderu.
4. Poczekaj, aż wczytają się modele, i naciśnij **F5**.

**Windows z instalatorem:** [KosmiczneUFO_Instalator.exe](https://github.com/mikipaw100-ai/kosmiczne-ufo/raw/main/pobierz/KosmiczneUFO_Instalator.exe) (56 MB). Nie ma podpisu cyfrowego, więc Defender może go zablokować. Wtedy zagraj przez Godota, tak jak wyżej.

**Linux:** pobierz [KosmiczneUFO_Linux.zip](https://github.com/mikipaw100-ai/kosmiczne-ufo/raw/main/pobierz/KosmiczneUFO_Linux.zip) (59 MB), rozpakuj i uruchom `KosmiczneUFO.x86_64`.

## Sterowanie

| Co | Mysz i klawiatura | Pad Xbox |
|---|---|---|
| Celowanie | Mysz | Prawa gałka |
| Lot | WASD | Lewa gałka |
| Góra / dół | Spacja / Ctrl | A / B |
| Dopalacz | Shift | LB |
| Ogień | Lewy przycisk | RB |
| Rakieta | Prawy przycisk | LT |
| Pauza | Esc | Start |

## Baza i ulepszenia

- Baza zawsze leci gdzieś obok Ciebie, także w czasie walki. Pokazuje ją znacznik „Baza”.
- Żeby wejść, po prostu wleć w otwarty hangar. Statek sam wyląduje, a osłona się naładuje.
- Kryształy z kosmitów i rozbitych skał od razu trafiają na Twoje konto.
- W bazie kupisz mocniejsze miniguny, osłonę, dopalacz i baterię (po 5 poziomów). Pad: A kupuje, B odlatuje. Klawiatura: Enter i Esc, albo mysz.
- Kryształy, ulepszenia i rakiety zapisują się same. Skasujesz je w pauzie przyciskiem „Zacznij od nowa”.

## Rakiety samonaprowadzające

- Kupujesz je w bazie: 3 rakiety za 6 kryształów. Na statku mieści się 12.
- Pomarańczowy romb pokazuje kosmitę, w którego poleci następna rakieta. Wybiera tego, który jest najbliżej celownika.
- Rakieta sama skręca za celem, a jej wybuch rani wszystkich kosmitów w pobliżu. Gdy cel zniknie, szuka następnego.
- Jak rakiety się skończą, trzeba wrócić do bazy i dokupić nowe.

![Rakiety w walce i w sklepie](zrzuty/rakiety.jpg)

## Kosmici

| Statek | Od fali | Jaki jest |
|---|---|---|
| Skuter | 1 | mały i zwinny |
| Ślizgacz | 1 | dwuosobowy, strzela też plazmą |
| Osa | 2 | najszybsza, robi naloty |
| Płaszczka | 3 | trzyma się daleko i celnie strzela plazmą |
| Żuk | 4 | powolny i opancerzony, dwie armaty plazmy |

![Osa, Żuk i Płaszczka](zrzuty/nowi_kosmici.jpg)

## Jak otworzyć projekt

1. Pobierz [Godot 4.8](https://godotengine.org/download).
2. W menedżerze projektów wybierz **Importuj** i wskaż plik `project.godot`.
3. Naciśnij F5, żeby zagrać.

## Co jest w środku

- `sceny/`: statek, kosmici, baza, sklep, meteoryty, planety i cała gra
- `skrypty/`: lot, strzelanie, rakiety, fale kosmitów, baza, ulepszenia, meteoryty, wybuchy
- `shadery/`: niebo, planety, osłona, płomienie
- `modele/`: modele 3D zrobione w Blenderze
- `dzwieki/`: dźwięki
- `blender/`: pociski kosmitów, meteoryt, statek-baza, kryształ, osa, żuk, płaszczka i rakieta do edycji w Blenderze
- `pobierz/`: gotowa gra na Windows i Linux
- `instalator/`: skrypt instalatora na Windows (NSIS)

![Baza, hangar i ulepszenia](zrzuty/baza_w_grze.jpg)

![Kosmici z bliska](zrzuty/kosmici.jpg)

![Meteoryty](zrzuty/meteoryty.jpg)
