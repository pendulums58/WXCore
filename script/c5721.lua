-- WXDi-P13-027 サシェ・アンジュレーション
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からシグニを１枚までと、そのシグニと共通するクラスを持ち無色ではないシグニを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- 2장이면 클래스를 공유하고 적어도 하나(두 번째로 고른 것)는 무색이 아니다
    Duel.SetSelectCheck(function(g)
      if g:GetCount()<2 then return true end
      return aux.ShareClass(g) and g:Filter(function(x) return x:GetColor()~=0 end,nil):GetCount()>=1
    end)
    local _,rest=aux.ExcavateToHand(tp,5,Card.IsSigni,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
