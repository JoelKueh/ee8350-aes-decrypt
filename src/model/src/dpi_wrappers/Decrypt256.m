function P = Decrypt256(C, K)
	RoundKeys = KeyExpand(K, uint8(14));
	P = Decrypt(C, RoundKeys, uint8(14));
end
