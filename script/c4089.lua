-- WX25-P3-008 竜頭蛇尾
-- あなたのエナゾーンにあるカードの枚数が対戦相手より２枚以上多いかぎり、このアーツの使用コストは《緑×2》減る。（使用コストはその増減が決まった後で支払う）
-- あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
local function ena(p) return Duel.GetMatchingGroup(nil,p,LOCATION_ENA,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base) if ena(tp)>=ena(1-tp)+2 then return Duel.ReduceCost(base,"{G}",2) end return base end)
  e1:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
