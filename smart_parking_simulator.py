# -*- coding: utf-8 -*-
"""Simulateur GPS interactif Smart Parking. Python 3.9+, aucune dépendance.
À lancer dans un terminal séparé de flutter run.
"""
import argparse
import json
import math
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time
import urllib.request

INITIAL = (36.795872, 10.180636)  # latitude, longitude
DESTINATION = (36.800800, 10.180100)
DESTINATIONS = {
    '1': ('Destination de demonstration', DESTINATION),
    '2': ('Gare Barcelone', (36.795244, 10.180582)),
    '3': ('Gare TGM - Tunis Marine', (36.800556, 10.191944)),
    '4': ('La Marsa', (36.878180, 10.324660)),
    '5': ('Centre Urbain Nord', (36.839500, 10.197500)),
}
INTERVAL = 7.0
MAX_POSITIONS = 15
MAX_WALKING_POSITIONS = 5
ENDPOINT = os.environ.get('VALHALLA_ROUTE_ENDPOINT', 'https://valhalla1.openstreetmap.de/route')

# Coordonnées des parkings de lib/data/seed_data.dart.
PARKINGS = {1: ('City Center', (36.8008, 10.1801)),
 2: ('Central Station', (36.7959, 10.1805)),
 3: ('Medina', (36.7972, 10.1713)),
 4: ('Avenue', (36.8115, 10.184)),
 5: ('Municipal', (36.799, 10.1858)),
 6: ('Riverside', (36.8327, 10.2297)),
 7: ('Green Parking', (36.8425, 10.1907)),
 8: ('Smart Garage', (36.8361, 10.2371)),
 9: ('Business Center', (36.8474, 10.2732)),
 10: ('Mall Parking', (36.8665, 10.1647)),
 11: ('University', (36.818, 10.147)),
 12: ('Eco Parking', (36.8553, 10.2981)),
 13: ('Royal Garage', (36.8299, 10.1681)),
 14: ('Park & Ride', (36.8625, 10.1956)),
 15: ('Premium Parking', (36.909, 10.285)),
 16: ('Smart Central', (36.80019, 10.180402)),
 17: ('Barcelone Gare', (36.794700, 10.179600)),
 18: ('Marine Gare', (36.801556, 10.192000)),
 19: ('Marine Sud', (36.799256, 10.191944)),
 20: ('Barcelone Recharge', (36.801500, 10.180500)),
 21: ('Marine Access', (36.800556, 10.178000)),
 22: ('Centre Access', (36.800400, 10.180300)),
 23: ('La Marsa Central', (36.879400, 10.325000)),
 24: ('Nord Central', (36.841500, 10.197500)),
 25: ('Nord Est', (36.839500, 10.201500)),
 26: ('Nord Access', (36.845500, 10.197500)),
 27: ('Nord Recharge', (36.839500, 10.205500)),
 28: ('Nord Horizon', (36.851500, 10.197500)),
 29: ('Nord Parc', (36.839500, 10.213500))}

OFFLINE_CAR = [(36.795872, 10.180636),
 (36.795806, 10.180638),
 (36.795688, 10.180662),
 (36.795733, 10.181135),
 (36.795768, 10.181223),
 (36.795841, 10.181279),
 (36.795942, 10.181313),
 (36.796696, 10.181209),
 (36.796741, 10.181677),
 (36.796743, 10.18173),
 (36.796777, 10.181859),
 (36.796783, 10.181913),
 (36.79684, 10.182839),
 (36.796887, 10.183823),
 (36.796948, 10.184776),
 (36.797004, 10.185636),
 (36.797078, 10.186743),
 (36.797131, 10.187493),
 (36.797595, 10.187409),
 (36.798027, 10.18732),
 (36.79805, 10.187316),
 (36.798089, 10.187309),
 (36.798453, 10.18722),
 (36.79892, 10.187121),
 (36.79929, 10.187046),
 (36.799338, 10.18697),
 (36.799516, 10.186565),
 (36.799646, 10.186475),
 (36.799696, 10.186456),
 (36.799744, 10.186444),
 (36.799879, 10.18645),
 (36.800039, 10.186457),
 (36.800066, 10.186486),
 (36.800095, 10.186511),
 (36.800147, 10.186542),
 (36.800203, 10.186558),
 (36.800261, 10.18656),
 (36.80031, 10.18655),
 (36.800317, 10.186548),
 (36.80037, 10.186522),
 (36.800418, 10.186483),
 (36.800456, 10.186438),
 (36.800486, 10.186384),
 (36.800508, 10.186324),
 (36.800521, 10.18626),
 (36.800524, 10.186194),
 (36.800517, 10.186128),
 (36.800512, 10.18611),
 (36.8005, 10.186065),
 (36.800475, 10.186007),
 (36.800441, 10.185956),
 (36.8004, 10.185914),
 (36.800354, 10.185882),
 (36.800321, 10.185776),
 (36.800304, 10.185725),
 (36.800292, 10.185642),
 (36.800246, 10.185182),
 (36.800192, 10.184573),
 (36.800142, 10.184075),
 (36.800128, 10.183942),
 (36.800039, 10.183076),
 (36.799984, 10.182508),
 (36.799965, 10.182372),
 (36.799952, 10.182235),
 (36.799877, 10.181486),
 (36.799863, 10.181385),
 (36.799859, 10.181337),
 (36.799852, 10.181257),
 (36.79977, 10.180466),
 (36.799911, 10.180442),
 (36.80019, 10.180402)]

OFFLINE_WALK = [(36.80019, 10.180402),
 (36.800511, 10.180355),
 (36.800491, 10.180072),
 (36.800749, 10.180048),
 (36.800749, 10.180048)]


def distance(a, b):
    lat = math.radians((a[0] + b[0]) / 2)
    return math.hypot((a[0]-b[0])*111195, (a[1]-b[1])*111195*math.cos(lat))


def interpolate(a, b, t):
    return (a[0] + (b[0]-a[0])*t, a[1] + (b[1]-a[1])*t)


def clean(points):
    result = []
    for p in points:
        p = tuple(p)
        if not result or distance(result[-1], p) > .1:
            result.append(p)
    return result


def resample(points, spacing):
    """Échantillonne selon la longueur de la route, conserve les deux extrémités."""
    points = clean(points)
    if len(points) < 2:
        return points
    out = [points[0]]
    remaining = spacing
    for a, b in zip(points, points[1:]):
        length = distance(a, b)
        while length >= remaining and length > 0:
            a = interpolate(a, b, remaining / length)
            out.append(a)
            length = distance(a, b)
            remaining = spacing
        remaining -= length
    if distance(out[-1], points[-1]) > .1:
        # Évite un dernier micro-pas mais conserve la destination exacte.
        if len(out) > 1 and distance(out[-1], points[-1]) < 2:
            out[-1] = points[-1]
        else:
            out.append(points[-1])
    elif len(out) > 1:
        out[-1] = points[-1]
    return out


def limit_positions(points, off_indices, limit=MAX_POSITIONS):
    """Limit injections while retaining endpoints and all deviation fixes."""
    if len(points) <= limit:
        return points, off_indices
    selected = {0, len(points) - 1, *off_indices}
    if len(selected) > limit:
        raise ValueError('Trop de positions obligatoires pour la limite GPS.')
    # Resampled route points are already ordered; fill the widest gaps first.
    while len(selected) < limit:
        ordered = sorted(selected)
        left, right = max(zip(ordered, ordered[1:]), key=lambda pair: pair[1] - pair[0])
        selected.add((left + right) // 2)
    ordered = sorted(selected)
    return [points[i] for i in ordered], {
        new_index for new_index, original_index in enumerate(ordered)
        if original_index in off_indices
    }


def decode_polyline6(encoded):
    index = 0
    lat = lon = 0
    points = []
    def read():
        nonlocal index
        result = shift = 0
        while True:
            if index >= len(encoded):
                raise ValueError('Polyline Valhalla incomplète')
            b = ord(encoded[index]) - 63
            index += 1
            result |= (b & 31) << shift
            if b < 32:
                return ~(result >> 1) if result & 1 else result >> 1
            shift += 5
            if shift > 35:
                raise ValueError('Polyline Valhalla invalide')
    while index < len(encoded):
        lat += read()
        lon += read()
        points.append((lat / 1e6, lon / 1e6))
    return points


def request_route(start, end, profile):
    if distance(start, end) < 2:
        return clean([start, end])
    payload = {'locations': [{'lat': p[0], 'lon': p[1]} for p in (start, end)],
               'costing': profile, 'units': 'kilometers',
               'language': 'en-US', 'directions_type': 'instructions'}
    req = urllib.request.Request(ENDPOINT, json.dumps(payload).encode(),
        headers={'Content-Type': 'application/json', 'Accept': 'application/json',
                 'User-Agent': 'smart-parking-university-demo/1.0'})
    with urllib.request.urlopen(req, timeout=25) as response:
        data = json.load(response)
    points = []
    for leg in data['trip']['legs']:
        points.extend(decode_polyline6(leg['shape']))
    if not points:
        raise ValueError('Itinéraire vide')
    return clean([start, *points, end])


def offline_route(parking_id, profile, end=None):
    if parking_id != 16:
        raise RuntimeError('Les CSV intégrés couvrent uniquement Smart Central (16).')
    if profile == 'auto':
        return clean(OFFLINE_CAR)
    if end is not None and distance(end, DESTINATION) > 2:
        raise RuntimeError('Le trajet a pied hors ligne couvre uniquement la destination de demonstration.')
    return clean([*OFFLINE_WALK, DESTINATION])


def get_route(parking_id, profile, start, end, offline):
    if offline:
        print('  Source : CSV intégré (hors ligne).')
        return offline_route(parking_id, profile, end)
    try:
        print('  Calcul de la trajectoire via Valhalla...')
        return request_route(start, end, profile)
    except Exception as exc:
        if parking_id == 16:
            print(f'  Valhalla indisponible ({exc}). Utilisation du CSV intégré.')
            return offline_route(parking_id, profile, end)
        raise RuntimeError(f'Valhalla indisponible : {exc}. Réessaye ou choisis Smart Central.') from exc


def cross_track(point, route):
    """Distance minimale en mètres à la polyligne locale."""
    k = 111195 * math.cos(math.radians(point[0]))
    def xy(p):
        return ((p[1]-point[1])*k, (p[0]-point[0])*111195)
    best = float('inf')
    for a, b in zip(route, route[1:]):
        x, y = xy(a)
        u, v = xy(b)
        dx, dy = u-x, v-y
        denom = dx*dx + dy*dy
        t = max(0., min(1., -(x*dx+y*dy)/denom)) if denom else 0.
        best = min(best, math.hypot(x+t*dx, y+t*dy))
    return best


def deviation_route(raw, normal, profile):
    """Construit une perturbation GPS artificielle avec des fixes distincts hors route.
    Aucun recalcul interne de l'application n'est simulé ou forcé.
    """
    # L'app exige 3 positions distinctes, seuils de base 35 m / 20 m.
    # Les marges couvrent aussi l'ajustement du seuil lié à la précision GPS.
    margin = 60 if profile == 'auto' else 35
    deviation_count = 4 if profile == 'auto' else 3
    if len(normal) < 5:
        raise ValueError('Trajet trop court pour une déviation significative.')
    for i in range(1, min(len(normal)-3, max(2, len(normal)//2))):
        anchor = normal[i]
        k = 111195 * math.cos(math.radians(anchor[0]))
        # Recherche un côté libre de la polyligne, sans supposer la direction.
        for heading in range(0, 360, 45):
            angle = math.radians(heading)
            step = 18 if profile == 'auto' else 5
            offset = margin + 12
            dev = []
            for j in range(deviation_count):
                # Écart initial, puis progression latérale : fixes distincts.
                east = offset*math.cos(angle) - j*step*math.sin(angle)
                north = offset*math.sin(angle) + j*step*math.cos(angle)
                dev.append((anchor[0]+north/111195, anchor[1]+east/k))
            if all(cross_track(p, raw) > margin for p in dev):
                # Retour progressif vers le tracé normal, puis destination.
                rejoin = normal[i+2]
                bridge = resample([dev[-1], rejoin], 40 if profile == 'auto' else 14)
                # Ne pas répéter les jonctions.
                points = clean([*normal[:i+1], *dev, *bridge[1:], *normal[i+3:]])
                return points, set(range(i+1, i+1+deviation_count))
    raise ValueError(f'Impossible de créer {deviation_count} positions hors route sur cette trajectoire.')


def choose(prompt, allowed):
    while True:
        value = input(prompt).strip().lower()
        if value in allowed:
            return value
        print('  Choix invalide. Options : ' + ', '.join(allowed))


def confirm(prompt):
    return choose(prompt + ' [o/n] : ', ('o','n')) == 'o'


class Emulator:
    def __init__(self, dry_run, requested_serial=None):
        self.dry_run = dry_run
        self.serial = requested_serial
        if dry_run:
            return
        candidates = [shutil.which('adb')]
        for root in (os.environ.get('ANDROID_HOME'), os.environ.get('ANDROID_SDK_ROOT'),
                     str(Path(os.environ.get('LOCALAPPDATA','')) / 'Android' / 'Sdk')):
            if root:
                candidates.append(str(Path(root) / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')))
        self.adb = next((x for x in candidates if x and Path(x).is_file()), None)
        if not self.adb:
            raise RuntimeError('ADB introuvable. Ajoute Android SDK/platform-tools au PATH.')
        response = self.run(['devices'])
        emulators = [line.split()[0] for line in response.splitlines()
                     if line.startswith('emulator-') and len(line.split()) >= 2 and line.split()[1] == 'device']
        if not emulators:
            raise RuntimeError('Aucun émulateur Android connecté. Lance le Pixel 7a puis réessaie.')
        if requested_serial:
            if requested_serial not in emulators:
                raise RuntimeError(f'Émulateur indisponible : {requested_serial}')
        elif len(emulators) == 1:
            self.serial = emulators[0]
        else:
            print('Émulateurs : ' + ', '.join(emulators))
            self.serial = choose('Numéro de série : ', tuple(emulators))
        print(f'ADB connecté : {self.serial}')

    def run(self, args):
        p = subprocess.run([self.adb, *args], capture_output=True, text=True,
                           timeout=12, check=False)
        result = p.stdout.strip()
        if p.returncode != 0 or any(line.strip().upper().startswith('KO') for line in result.splitlines()):
            raise RuntimeError(f'Erreur ADB : {p.stderr.strip() or result}')
        return result

    def inject(self, point):
        lat, lon = point
        if not self.dry_run:
            # ADB geo fix prend longitude PUIS latitude.
            self.run(['-s', self.serial, 'emu', 'geo', 'fix', f'{lon:.7f}', f'{lat:.7f}'])


def replay(emu, points, interval, profile, off_indices):
    label = 'VOITURE' if profile == 'auto' else 'À PIED'
    print(f'\n{label} : {len(points)} positions | intervalle {interval:g} s | durée ~{(len(points)-1)*interval/60:.1f} min')
    for idx, p in enumerate(points):
        started = time.monotonic()
        emu.inject(p)
        mark = '  [DÉVIATION INJECTÉE]' if idx in off_indices else ''
        print(f'  [{idx+1:02}/{len(points):02}] GPS : {p[0]:.6f}, {p[1]:.6f}{mark}', flush=True)
        if idx < len(points)-1:
            time.sleep(max(0, interval-(time.monotonic()-started)))
    print('  Injection terminée. Vérifie l’arrivée dans Smart Parking.')


def select_parking(offline):
    print('\nPARKINGS DE L’APPLICATION')
    for i,(name, _) in PARKINGS.items():
        print(f'  {i:2}. {name}' + ('  [CSV hors ligne disponible]' if i == 16 else ''))
    options = ('16','q') if offline else (*map(str,PARKINGS),'q')
    if offline:
        print('  Mode hors ligne : seul le parking 16 est disponible pour les trajets.')
    value = choose('Parking réservé dans l’application (numéro, q = retour) : ', options)
    return None if value == 'q' else int(value)


def leg(emu, parking_id, profile, start, end, args):
    label = 'voiture' if profile == 'auto' else 'à pied'
    print(f'\nTRAJET {label.upper()}')
    if distance(start,end) < 8:
        print('  Départ et arrivée presque identiques. Pas de trajet significatif.')
        if confirm('Injecter la position d’arrivée et continuer ?'):
            emu.inject(end)
            return True
        return False
    try:
        raw = get_route(parking_id, profile, start, end, args.offline)
    except RuntimeError as exc:
        print('  ' + str(exc))
        return False
    spacing = 55 if profile == 'auto' else 14
    normal = resample(raw, spacing)
    while True:
        print('  1. Trajet normal\n  2. Trajet avec déviation GPS\n  q. Annuler le cycle')
        mode = choose('Choisir le scénario : ', ('1','2','q'))
        if mode == 'q':
            return False
        if mode == '1':
            points, marks = normal, set()
            break
        try:
            points, marks = deviation_route(raw, normal, profile)
            print(f'  Déviation artificielle : {len(marks)} positions GPS hors du tracé de référence.')
            break
        except ValueError as exc:
            print('  ' + str(exc) + ' Choisis le trajet normal ou annule.')
    if not confirm(f'L’application est en navigation {label}. Lancer les injections ?'):
        return False
    limit = MAX_POSITIONS if profile == 'auto' else MAX_WALKING_POSITIONS
    points, marks = limit_positions(points, marks, limit)
    replay(emu, points, 0 if args.dry_run else args.interval, profile, marks)
    return True


def select_destination(offline):
    print('\nDESTINATIONS')
    for number, (name, _) in DESTINATIONS.items():
        print(f'  {number}. {name}')
    if offline:
        print('  Hors ligne : seule la destination de demonstration dispose d un trajet a pied.')
    options = ('', '1', 'q') if offline else ('', *DESTINATIONS, 'q')
    choice = choose('Destination (numero, Entree = 1, q = retour) : ', options)
    if choice == 'q':
        return None
    return DESTINATIONS[choice or '1']


def cycle(emu, args):
    print('\n' + '='*58 + '\n  NOUVELLE SIMULATION SMART PARKING\n' + '='*58)
    if not confirm('Injecter la position GPS initiale ?'):
        return
    emu.inject(INITIAL)
    print(f'  Position initiale : {INITIAL[0]:.6f}, {INITIAL[1]:.6f}')
    print('  Dans Smart Parking : rechercher, sélectionner et confirmer un parking.')
    parking_id = select_parking(args.offline)
    if parking_id is None:
        return
    selected_destination = select_destination(args.offline)
    if selected_destination is None:
        return
    destination_name, destination = selected_destination
    print(f'  Destination : {destination_name} | {destination[0]:.6f}, {destination[1]:.6f}')
    name, parking = PARKINGS[parking_id]
    print(f'  Parking : {name} | {parking[0]:.6f}, {parking[1]:.6f}')
    if not leg(emu, parking_id, 'auto', INITIAL, parking, args):
        return
    print('\nPAUSE : attends la notification d’arrivée, puis confirme "I’ve parked my car".')
    if not confirm('Commencer le déplacement à pied ?'):
        return
    if not leg(emu, parking_id, 'pedestrian', parking, destination, args):
        return
    print('\nSIMULATION TERMINÉE — destination finale atteinte par le simulateur.')
    print('Vérifie la notification / l’écran d’arrivée dans l’application.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--offline', action='store_true', help='Utiliser uniquement les CSV Smart Central intégrés')
    parser.add_argument('--dry-run', action='store_true', help='Tester le menu sans ADB ni délais')
    parser.add_argument('--serial', help='Sélectionner un émulateur ADB (ex. emulator-5554)')
    parser.add_argument('--interval', type=float, default=INTERVAL, help='Intervalle GPS en secondes (défaut : 7)')
    args = parser.parse_args()
    if not math.isfinite(args.interval) or args.interval <= 0:
        parser.error('--interval doit être strictement positif')
    print('SMART PARKING — SIMULATEUR GPS INTERACTIF')
    if args.dry_run:
        print('MODE TEST : aucune injection réelle, aucun délai.')
    try:
        emu = Emulator(args.dry_run, args.serial)
        while True:
            try:
                cycle(emu, args)
            except (RuntimeError, subprocess.TimeoutExpired) as exc:
                print(f'\nSimulation interrompue : {exc}')
            print('\n1. Recommencer\n2. Quitter')
            if choose('Ton choix : ', ('1','2')) == '2':
                break
    except (KeyboardInterrupt, EOFError):
        print('\nArrêt demandé.')
    except (RuntimeError, subprocess.TimeoutExpired) as exc:
        print(f'\nErreur : {exc}')
        return 1
    print('Simulateur arrêté. L’application Flutter reste indépendante.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
