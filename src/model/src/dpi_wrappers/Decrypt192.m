function P = Decrypt192(C, K)
	RoundKeys = KeyExpand(K, uint8(12));
	P = Decrypt(C, RoundKeys, uint8(12));
end
