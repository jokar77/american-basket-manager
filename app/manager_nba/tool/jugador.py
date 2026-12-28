#!/usr/bin/env python3
"""Encuentra a alguien por su nombre real y cambia sus datos en el juego.

Los ficheros del juego no llevan nombres reales, solo un código que se
calcula del nombre (ver lib/domain/codigo_de_jugador.dart). Ejemplos:

  python3 tool/jugador.py "Nombre Apellido"
  python3 tool/jugador.py "Nombre Apellido" --equipo MIA --dorsal 9
"""
import argparse
import json
import pathlib
import re
import sys

DATOS = pathlib.Path(__file__).resolve().parent.parent / 'assets/data'
DART = DATOS.parent.parent / 'lib/domain/codigo_de_jugador.dart'


def codigo_de(nombre):
    # La tabla de tildes se lee del propio Dart: una sola, no dos.
    tildes = dict(re.findall(r"'(.)': '(.)'", DART.read_text('utf-8')))
    h = 0x811C9DC5
    for letra in nombre.lower():
        letra = tildes.get(letra, letra)
        if 'a' <= letra <= 'z':
            h = ((h ^ ord(letra)) * 0x01000193) & 0xFFFFFFFF
    return f'J-{h:08x}'


def main():
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawTextHelpFormatter)
    p.add_argument('nombre')
    p.add_argument('--equipo')
    p.add_argument('--dorsal', type=int)
    p.add_argument('--salario', type=int)
    p.add_argument('--anios', type=int, help='años de contrato')
    a = p.parse_args()

    codigo = codigo_de(a.nombre)
    ruta = DATOS / 'datos_reales.json'
    reales = json.loads(ruta.read_text('utf-8'))
    jugadores = json.loads((DATOS / 'jugadores.json').read_text('utf-8'))
    ficha = next((j for j in jugadores if j['nombre_real'] == codigo), None)
    if ficha is None:
        sys.exit(f'{codigo}: no está en el juego. ¿Está bien escrito?')

    cambios = {k: v for k, v in {
        'equipo': a.equipo, 'dorsal': a.dorsal, 'salario': a.salario,
        'anios_contrato': a.anios}.items() if v is not None}
    if cambios:
        if a.equipo and a.equipo not in {j['equipo'] for j in jugadores}:
            sys.exit(f'{a.equipo}: no conozco ese equipo.')
        # Lo de datos_reales.json manda sobre el equipo de jugadores.json.
        reales.setdefault(codigo, {}).update(cambios)
        ruta.write_text(json.dumps(reales, ensure_ascii=False, indent=2,
                                   sort_keys=True), 'utf-8')
    datos = reales.get(codigo, {})
    print(codigo, ficha['nombre_ficticio'], ficha['media'],
          {'equipo': ficha['equipo'], **datos})


if __name__ == '__main__':
    main()
