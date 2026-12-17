clear; clc;

tsv_file = 'vectors.tsv';
addpath('src');

% Read the vectors from the tsv file into a table
T = readtable(tsv_file, ...
    'FileType',          'text', ...
    'Delimiter',         '\t', ...
    'ReadVariableNames', false, ...
    'Format',            '%s%s%d%s', ...
    'TextType',          'string');
T.Properties.VariableNames = {'Suite', 'Type', 'Bits', 'Hex'};

% Group the vectors into test suites that will be run one by one
suites = unique(T.Suite, 'stable');
fprintf('Loaded %d suites from %s\n\n', numel(suites), tsv_file);

total_passed = 0;
total_vecs   = 0;

for s = 1:numel(suites)
    % Fetch the current suite to run from the table
    name = suites(s);
    rows = T(T.Suite == name, :);

    % Fetch the text from the table
    kt_hex = rows.Hex(rows.Type == "kt");
    pt_hex = rows.Hex(rows.Type == "pt");
    ct_hex = rows.Hex(rows.Type == "ct");

    if isempty(kt_hex) || isempty(pt_hex) || isempty(ct_hex)
        fprintf('[ERROR] %-28s (missing kt, pt, or ct)\n', name);
        continue;
    end

    % Convert the hex text to integers
    K  = hex_to_states(kt_hex);
    PT = hex_to_states(pt_hex);
    CT = hex_to_states(ct_hex);

    num_cols   = size(K, 2);
    key_bits   = num_cols * 32;
    num_rounds = uint8(num_cols + 6);

    % Verify that the number of columns is 4, 6, or 8 (128/192/256-bit)
    assert(ismember(num_cols, [4, 6, 8]), ...
        '%s: unsupported key width (%d columns)', name, num_cols);

    % Find the number of vectors in the set
    N = max([size(K, 3), size(PT, 3), size(CT, 3)]);

    % Iterate over the vectors one by one
    for i = 1:N
        key_i = K(:, :, min(i, size(K, 3)));
        pt_i  = PT(:, :, min(i, size(PT, 3)));
        ct_i  = CT(:, :, min(i, size(CT, 3)));

        RK    = KeyExpand(key_i, num_rounds);
        P_out = Decrypt(ct_i, RK, num_rounds);
        C_out = Encrypt(pt_i, RK, num_rounds);

        assert(isequal(P_out, pt_i), '%s (AES-%d) vector %d: Decrypt mismatch', name, key_bits, i);
        assert(isequal(C_out, ct_i), '%s (AES-%d) vector %d: Encrypt mismatch', name, key_bits, i);
    end

    % Print the resutls of the suite
    total_passed = total_passed + 1;
    total_vecs   = total_vecs + N;
    fprintf('[PASS] %-28s [AES-%d] (%d/%d vectors)\n', name, key_bits, N, N);
end

% Print the results of the test
fprintf('\nSummary: %d/%d suites passed (%d total blocks verified)\n', ...
    total_passed, numel(suites), total_vecs);

% Converts array of N hex strings into 4xNumColsxN uint8 matrices
function states = hex_to_states(hex_col)
    N         = numel(hex_col);                 % Counts the number of vectors in the array
    num_bytes = strlength(hex_col(1)) / 2;      % Counts the number of bytes in a vector
    num_cols  = num_bytes / 4;                  % Converts from bytes to State columns
    states    = zeros(4, num_cols, N, 'uint8'); % Initialize the 4xNumColsxN matrix

    % Populate the 4xNumColsxN matrix
    for i = 1:N
        bytes = uint8(sscanf(hex_col(i), '%2x'));
        states(:, :, i) = reshape(bytes, 4, num_cols);
    end
end
