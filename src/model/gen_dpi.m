clear; clc;

addpath('src');
addpath('src/dpi_wrappers');

% AES-128
dpigen -args {zeros(4,4,'uint8'), zeros(4,4,'uint8')} Decrypt128

% AES-192
dpigen -args {zeros(4,4,'uint8'), zeros(4,6,'uint8')} Decrypt192

% AES-256
dpigen -args {zeros(4,4,'uint8'), zeros(4,8,'uint8')} Decrypt256
