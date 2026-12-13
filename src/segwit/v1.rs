use anyhow::Result;
use bdk_wallet::bitcoin::{Address, Amount, FeeRate, Transaction};

use crate::segwit::wallet::MyWallet;

pub fn sign(
    wallet: &mut MyWallet,
    pay_addr: Address,
    pay_amount: Amount,
    fee_rate: FeeRate,
) -> Result<Transaction> {
    let mut psbt = {
        let mut builder = wallet.wallet.build_tx();
        builder.only_witness_utxo();
        builder.add_recipient(pay_addr.script_pubkey(), pay_amount);
        builder.fee_rate(fee_rate);
        builder.finish()?
    };
    let secp = wallet.wallet.secp_ctx();
    psbt.sign(&wallet.xprv, secp)
        .map_err(|_e| anyhow::anyhow!("sign"))?;
    let finalized = wallet
        .wallet
        .finalize_psbt(&mut psbt)
        .inspect_err(|e| eprintln!("finalize_psbt: {e}"))?;
    if !finalized {
        anyhow::bail!("fail finalize")
    }
    Ok(psbt.extract_tx()?)
}
