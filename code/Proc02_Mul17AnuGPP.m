%% ===== 2001–2022 整段一次性：GPP 去季节 + 非迭代鲁棒去趋势（保存结果） =====
clear; clc; addpath(genpath('./'));

Path_Mul17GPPts   = '../output/01_Mul17MonGPPts/';     % MOD17MonGPP.AYYYY.CMG050DEG.tif (300x720x12)
Path_AnuGPP = '../output/02_Mul17AnuGPP/';

system(['rm -rf ', Path_AnuGPP]); 
system(['mkdir -p ', Path_AnuGPP]);

MulYrGPP = [];

for Year = 2001:2022
    YearName = num2str(Year,'%d');

    YrGPPmon = readgeoraster([Path_Mul17GPPts,'MOD17MonGPP.A',YearName,'.CMG050DEG.tif']);
    AnuGPP = sum(YrGPPmon,3,'omitnan'); 

    MulYrGPP = cat(3, MulYrGPP, AnuGPP); 
end

%% 保存
save([Path_AnuGPP,'AnuGPP.A2001A2022.mat'],'-regexp','^MulYrGPP*');

