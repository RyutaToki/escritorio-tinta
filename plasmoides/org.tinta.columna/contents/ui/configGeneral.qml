import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
Kirigami.FormLayout {
    property alias cfg_ciudad: ciudad.text
    property real cfg_latitud; property real cfg_longitud
    QQC.TextField { id: ciudad; Kirigami.FormData.label: "Ciudad (solo el nombre que se muestra):" }
    QQC.TextField { Kirigami.FormData.label: "Latitud:"; text: cfg_latitud; onEditingFinished: cfg_latitud = Number(text.replace(",", ".")) }
    QQC.TextField { Kirigami.FormData.label: "Longitud:"; text: cfg_longitud; onEditingFinished: cfg_longitud = Number(text.replace(",", ".")) }
    QQC.Label { text: "Busca las coordenadas de tu ciudad en open-meteo.com"; opacity: 0.7 }
}
