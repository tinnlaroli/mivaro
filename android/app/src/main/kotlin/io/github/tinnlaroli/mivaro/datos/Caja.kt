package io.github.tinnlaroli.mivaro.datos

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.security.KeyStore
import java.util.Base64
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Cifra textos cortos con AES-256-GCM. La llave la da [llave] y no se guarda junto a ellos. */
class Caja(private val llave: () -> SecretKey) {
    fun cerrar(texto: String): String {
        val c = Cipher.getInstance(FORMA).apply { init(Cipher.ENCRYPT_MODE, llave()) }
        val dentro = c.doFinal(texto.toByteArray())
        return Base64.getEncoder().encodeToString(c.iv + dentro)
    }

    /** Lanza una excepción si se alteró o si la llave es otra. */
    fun abrir(cerrado: String): String {
        val b = Base64.getDecoder().decode(cerrado)
        require(b.size > UNICO) { "Texto incompleto" }
        val c = Cipher.getInstance(FORMA).apply { init(Cipher.DECRYPT_MODE, llave(), GCMParameterSpec(128, b, 0, UNICO)) }
        return c.doFinal(b, UNICO, b.size - UNICO).decodeToString()
    }

    companion object {
        private const val FORMA = "AES/GCM/NoPadding"
        private const val UNICO = 12
        private const val ALMACEN = "AndroidKeyStore"
        private const val NOMBRE = "mivaro-claves"

        /** Con una llave que Android guarda aparte y no deja sacar del teléfono. */
        val delTelefono = Caja(::llaveDelTelefono)

        @Synchronized
        private fun llaveDelTelefono(): SecretKey {
            val almacen = KeyStore.getInstance(ALMACEN).apply { load(null) }
            (almacen.getKey(NOMBRE, null) as? SecretKey)?.let { return it }
            return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ALMACEN).apply {
                init(
                    KeyGenParameterSpec.Builder(NOMBRE, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                        .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                        .setKeySize(256).build(),
                )
            }.generateKey()
        }
    }
}
