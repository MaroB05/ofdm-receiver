function validate_config(cfg)
%VALIDATE_CONFIG Check every setting; tx_file and apply_channel also check their own.
validate_tx_config(cfg.tx);
validate_channel_config(cfg.ch);
end
