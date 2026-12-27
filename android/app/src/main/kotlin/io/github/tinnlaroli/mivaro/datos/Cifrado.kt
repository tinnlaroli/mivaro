package io.github.tinnlaroli.mivaro.datos

import java.nio.ByteBuffer
import java.security.SecureRandom
import java.text.Normalizer
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * Cierra un archivo con una contraseña: AES-256-GCM, con la llave sacada por PBKDF2-HMAC-SHA256.
 * Formato: "MIVARO1", vueltas (4 bytes), sal (16), número único (12) y el contenido. Lo de antes del contenido no va
 * cifrado, pero sí firmado: si alguien lo cambia, no abre.
 */
object Cifrado {
    private val MARCA = "MIVARO1".toByteArray()
    private const val VUELTAS = 600_000
    private const val SAL = 16
    private const val UNICO = 12
    private val CABEZA = MARCA.size + 4 + SAL + UNICO
    const val MINIMO = 8

    fun cerrar(datos: ByteArray, clave: String, vueltas: Int = VUELTAS): ByteArray {
        require(clave.length >= MINIMO) { "La contraseña necesita al menos $MINIMO letras o números" }
        val azar = ByteArray(SAL + UNICO).also { SecureRandom().nextBytes(it) }
        val cabeza = ByteBuffer.allocate(CABEZA).put(MARCA).putInt(vueltas).put(azar).array()
        return cabeza + cifrador(Cipher.ENCRYPT_MODE, cabeza, clave).doFinal(datos)
    }

    fun abrir(archivo: ByteArray, clave: String): ByteArray {
        if (!es(archivo)) throw ArchivoInvalido("Ese archivo no es un respaldo de MiVaro")
        val cabeza = archivo.copyOf(CABEZA)
        try {
            return cifrador(Cipher.DECRYPT_MODE, cabeza, clave).doFinal(archivo, CABEZA, archivo.size - CABEZA)
        } catch (_: AEADBadTagException) {
            throw ArchivoInvalido("La contraseña no es esa, o el archivo está dañado")
        }
    }

    fun es(archivo: ByteArray) = archivo.size > CABEZA + 16 && archivo.copyOf(MARCA.size).contentEquals(MARCA)

    private fun cifrador(modo: Int, cabeza: ByteArray, clave: String): Cipher {
        val b = ByteBuffer.wrap(cabeza, MARCA.size, CABEZA - MARCA.size)
        val vueltas = b.int
        // Un archivo alterado podría pedir tantas que el teléfono no terminara nunca.
        if (vueltas !in 1_000..5_000_000) throw ArchivoInvalido("El archivo está dañado")
        val sal = ByteArray(SAL).also(b::get)
        val unico = ByteArray(UNICO).also(b::get)
        // La misma letra con acento se puede escribir de dos formas según el teclado.
        val letras = PBEKeySpec(Normalizer.normalize(clave, Normalizer.Form.NFC).toCharArray(), sal, vueltas, 256)
        val llave = SecretKeySpec(SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(letras).encoded, "AES")
        letras.clearPassword()
        return Cipher.getInstance("AES/GCM/NoPadding").apply {
            init(modo, llave, GCMParameterSpec(128, unico))
            updateAAD(cabeza)
        }
    }
}
