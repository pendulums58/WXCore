-- WXDi-CP02-025 阿慈谷ヒフミ
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からシグニを１枚までと、そのシグニと共通するクラスを持ち無色ではないシグニを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local function share_class(a,b)
  for _,ca in ipairs(a:GetClasses()) do
    for _,cb in ipairs(b:GetClasses()) do if ca==cb then return true end end
  end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sg=Group.CreateGroup()
    local c1=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() end,nil),0,1):GetFirst()
    if c1 then
      sg:AddCard(c1)
      local c2=Duel.SelectCards(tp,g:Filter(function(x)
        return x~=c1 and x:IsSigni() and not x:IsColor(COLOR_COLORLESS) and share_class(c1,x)
      end,nil),0,1):GetFirst()
      if c2 then sg:AddCard(c2) end
    end
    local rest=g:Filter(function(x) return not sg:IsContains(x) end,nil)
    if sg:GetCount()>0 then Duel.RevealCards(sg) Duel.SendToHand(sg) end
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
