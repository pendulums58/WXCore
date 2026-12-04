-- WXDi-P06-053 小装　ボーニャ
-- 【出】《無》《無》《無》：あなたのデッキの上からカードを５枚見る。その中から赤のシグニを１枚までと、白か青か緑か黒のシグニを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 5장 이하면 있는 만큼(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}{C}{C}")
  e1:SetOperation(function(e,tp)
    local red=function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end
    local other=function(x) return x:IsSigni() and x:GetColor()&(COLOR_WHITE|COLOR_BLUE|COLOR_GREEN|COLOR_BLACK)~=0 end
    Duel.SetSelectCheck(function(g)
      if g:GetCount()<2 then return true end
      local a=g:GetFirst()
      local b=g:Filter(function(x) return x~=a end,nil):GetFirst()
      return (red(a) and other(b)) or (other(a) and red(b))
    end)
    s.LookTake(tp,5,function(x) return red(x) or other(x) end,0,2)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
-- 「デッキの上からカードをｎ枚見る。その中から…を（ｍ枚まで）手札に加え、残りを好きな順番でデッキの一番下に置く」. min은 고를 수 있으면 반드시
function s.LookTake(tp,n,filter,min,max)
  local g=Duel.GetDecktopGroup(tp,n)
  local k=math.min(min,g:Filter(filter or function() return true end,nil):GetCount())
  local got,rest=aux.ExcavateToHand(tp,n,filter,k,max,true)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  return got
end
