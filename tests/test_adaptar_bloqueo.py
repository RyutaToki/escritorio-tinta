#!/usr/bin/env python3
# Pruebas de tema/bloqueo/adaptar-bloqueo.py: cambia el reloj del bloqueo de Plasma por el anillo de Tinta.
import importlib.machinery, importlib.util, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PLASMA = Path("/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml")
cargador = importlib.machinery.SourceFileLoader("adaptar", str(RAIZ / "tema" / "bloqueo" / "adaptar-bloqueo.py"))
A = importlib.util.module_from_spec(importlib.util.spec_from_loader("adaptar", cargador)); cargador.exec_module(A)

MINIMO = """Item {
        DropShadow {
            id: clockShadow
            anchors.fill: clock
            visible: !lockScreenUi.softwareRendering && config.alwaysShowClock
            radius: 7
        }

        Clock {
            id: clock
            property Item shadow: clockShadow
            visible: y > 0 && config.alwaysShowClock
            Layout.alignment: Qt.AlignBaseline
        }

        ListModel {
            id: users
        }
}
"""


class Adaptar(unittest.TestCase):
    def test_minimo(self):
        r = A.adaptar(MINIMO)
        self.assertIn("AnilloBloqueo {\n            id: clock\n            anchors.fill: parent", r)
        self.assertNotIn("Clock {", r)
        self.assertIn("id: clockShadow\n            anchors.fill: clock\n            visible: false", r)
        self.assertIn("ListModel {\n            id: users", r)   # lo de después, intacto

    def test_no_reconocido(self):
        self.assertIsNone(A.adaptar("Item { Text { text: 'otro bloqueo' } }\n"))
        self.assertIsNone(A.adaptar(MINIMO.replace("id: clockShadow", "id: otraSombra")))

    @unittest.skipUnless(PLASMA.is_file(), "no está el bloqueo de Plasma")
    def test_bloqueo_de_plasma(self):
        original = PLASMA.read_text()
        r = A.adaptar(original)
        self.assertIsNotNone(r)
        self.assertEqual(r.count("AnilloBloqueo {"), 1)
        self.assertEqual(r.count("{") - r.count("}"), original.count("{") - original.count("}"))


if __name__ == "__main__":
    unittest.main()
