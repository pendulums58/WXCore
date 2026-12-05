-- WXDi-P12-001 黒点の記憶 (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたのデッキの上からカードを３枚見る。その中から《ディソナアイコン》のカード１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【シグニバリア】１つと【ルリグバリア】１つを得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    local f=function(x) return x:IsSetCard(SET_DISSONA) end
    local n=Duel.GetDecktopGroup(tp,3):Filter(f,nil):GetCount()>0 and 1 or 0
    local _,rest=aux.ExcavateToHand(tp,3,f,n,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    -- 효과 데미지도 막고, 크러시는 막지 못한다. 루리그가 능력을 잃어도 남는다(FAQ 1·5)
    Duel.GainBarrier(tp,0)
    Duel.GainBarrier(tp,1)
  end)
  c:RegisterEffect(e1)
end
