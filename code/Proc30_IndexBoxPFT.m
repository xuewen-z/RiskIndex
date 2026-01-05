clear;clc;
addpath(genpath('./'));

Path_LandCover = '../input/';
Path_Hazard = '../output/05_Hazard17GPP/';
Path_Expose = '../output/06_Expose17GPP/';
Path_Sen   = '../output/07_Sen17GPP/';
Path_Capacity = '../output/08_Capa17GPP/';
Path_Vul    = '../output/09_Vul17GPP/';
Path_Risk   = '../output/10_Risk17GPP/';
Path_Boxdata   = '../output/30_IndexBox/';

system(['rm -rf ',Path_Boxdata]);
system(['mkdir -p ',Path_Boxdata]);

% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};
   
% === 干旱等级 ===
LevelNames = {'Moderate', 'Severe', 'Extreme'};

RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];  
[LandCover,R]= readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);


for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};
    
  % === 循环三个干旱等级 ===
    for lv = 1:numel(LevelNames)
        LvName = LevelNames{lv};
        
        % === 读入 H ===
        Hfile = [Path_Hazard,SPEIName,'.Hazard_',LvName,'.mat'];
        Hdata = load(Hfile);  % Hmap
        Hmap = Hdata.Hmap;

       
        % === 读入 V ===
        Vfile = [Path_Vul,'Vul_',SPEIName,LvName,'.mat']; 
        Vdata = load(Vfile);  % VMap
        Vmap = Vdata.VMap;
                   

        % === 读入 E ===
        Efile = [Path_Expose,'Expose.',SPEIName,'.NoneDrought','.mat'];
        Edata = load(Efile);  % ExposeMap (同维度)
        Emap = Edata.ExposeMap;
        

        % === 读入 S ===
        Sfile = [Path_Sen,'Sen_',SPEIName, LvName,'.mat'];
        Sdata = load(Sfile);  
        Senmap = Sdata.SenMap;
        
   
        % === 读入 gama ===
        Cfile = [Path_Capacity, 'Capa_', SPEIName, LvName,'.mat'];
        Cdata = load(Cfile);  % VMap
        Capamap = Cdata.CapaMap;
     
       
        % === 读入 R === [Path_Risk,'RiskTotal_',SPEIName,'.mat']
        Rfile = [Path_Risk,'Risk_',SPEIName,LvName,'.mat'];
        Rdata = load(Rfile);  % VMap
        Rmap = Rdata.RiskMap;
                   

         % === 保证维度一致 ===
        [nRow,nCol] = size(Hmap);
        mask_valid = isfinite(Hmap) & isfinite(Emap) & isfinite(Vmap) & isfinite(Rmap);

        % === 仅保留有效像元 ===
        H = Hmap(mask_valid);
        E = Emap(mask_valid);
        V = Vmap(mask_valid);
        R = Rmap(mask_valid);
        S = Senmap(mask_valid);
        C = Capamap(mask_valid);

        LC = LandCover(mask_valid);

        % === 定义LandCover类型（MODIS IGBP分类） ===
        VegTypes = [1 2 3 4 5 6 7 8 9 10];
        VegNames = {'ENF','EBF','DNF','DBF','MIF','CSH','OSH','WSA','SAV','GRA'};
        nType = numel(VegTypes);

        % === 初始化结果表 ===
        Stats = table('Size',[nType 10], ...
            'VariableTypes',{'double','string','double','double','double','double','double','double','double','double'}, ...
            'VariableNames',{'TypeID','Name','nPix','Mean_H','Mean_E','Mean_V','Mean_R','Mean_S','Mean_C','Var_R'});

        % === 循环计算各类平均值与方差 ===
        for i = 1:nType
            id = VegTypes(i);
            idx = LC == id;
            Stats.TypeID(i) = id;
            Stats.Name(i)   = VegNames{i};
            Stats.nPix(i)   = sum(idx);
            Stats.Mean_H(i) = mean(H(idx),'omitnan');
            Stats.Mean_E(i) = mean(E(idx),'omitnan');
            Stats.Mean_V(i) = mean(V(idx),'omitnan');
            Stats.Mean_R(i) = mean(R(idx),'omitnan');
            Stats.Mean_S(i) = mean(S(idx),'omitnan');
            Stats.Mean_C(i) = mean(C(idx),'omitnan');
            Stats.Var_R(i)  = var(R(idx),'omitnan');
        end

      
        BoxLC = [];
        BoxR  = [];
        BoxH = [];
        BoxE = [];
        BoxV = [];
        BoxS = [];
        BoxC = [];

        for i = 1:nType
            id = VegTypes(i);
            idx = LC == id;
            BoxLC = [BoxLC; repmat(VegNames(i), sum(idx), 1)];
            BoxR  = [BoxR; R(idx)];
            BoxH  = [BoxH; H(idx)];
            BoxE  = [BoxE; E(idx)];
            BoxV  = [BoxV; V(idx)];
            BoxS  = [BoxS; S(idx)];
            BoxC  = [BoxC; C(idx)];
        end
         save([Path_Boxdata,SPEIName,'.BoxData_',LvName,'.mat'],'-regexp','^Box*');
        
    end
           
end

