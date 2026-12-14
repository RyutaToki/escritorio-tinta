.pragma library
// Liquid Glass · Tinta — paleta y medidas compartidas por todos los widgets.
// Fondo actual: tinta-fondo-rotar deja una copia reducida en carpetaFondo (fondo-<época>.jpg) y los widgets la vigilan.
// Modo portátil (lo activa instalar-plasmoides.sh si el chasis es un portátil): menos animaciones continuas
// y sondeos más espaciados, para que la gráfica integrada y la batería descansen.
var portatil = false
var carpetaFondo = "file:///home/ryutatoki/.local/state/tinta-fondo"
var fondo   = "file:///var/lib/tinta-fondo/fondo.jpg"   // reserva si la carpeta está vacía
var cristal = Qt.rgba(14/255, 13/255, 16/255, 0.42)
var borde   = Qt.rgba(1, 1, 1, 0.16)
var brillo  = Qt.rgba(1, 1, 1, 0.18)
var isla    = "#08070a"
var texto   = "#f3efe9"
var suave   = "#b9b1a8"
var tenue   = Qt.rgba(243/255, 239/255, 233/255, 0.45)
var acento  = "#e2582c"
var acentoClaro = "#f08a5d"
var ok      = "#5fd08a"
var gpu     = "#8fb3e8"
var fuente  = "Inter"
var reloj   = "Space Grotesk"
var radio   = 26
var radioDock = 24
