function Cmap=yellow2red(WithNaN)

 
mycolorpoint=[[107 36 14];...
    [147 54 10];...
    [201 78 11];...
    [219 97 14];...
    [249 154 48];...
    [254 199 72];...
    [255 228 140];...
    [255 238 166]];%;...
    % [255 248 186];...
    % [255 255 227]
mycolorposition=[1 8 15 22 29 36 43 50];
mycolormap_r=interp1(mycolorposition,mycolorpoint(:,1),1:50,'linear','extrap');
mycolormap_g=interp1(mycolorposition,mycolorpoint(:,2),1:50,'linear','extrap');
mycolormap_b=interp1(mycolorposition,mycolorpoint(:,3),1:50,'linear','extrap');

colormap=[mycolormap_r',mycolormap_g',mycolormap_b']./255;
colormap=round(colormap*10^4)/10^4;

Yellow2Red=flipud(colormap);
    
  Cmap=Yellow2Red;

    if nargin<1
      WithNaN=0;
    end
    
    if WithNaN ~= 0
        Cmap=[1,1,1;Cmap];
    end
    
end