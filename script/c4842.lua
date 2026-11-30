-- WXDi-P00-010 タウィル＝エイボン
-- 【出】：あなたのデッキの上からカードを３枚見る。その中から赤と青と緑のシグニをそれぞれ１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 2색 시그니는 어느 한 색으로 센다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local cols={COLOR_RED,COLOR_BLUE,COLOR_GREEN}
    local signi=g:Filter(function(x) return x:IsSigni() and (x:IsColor(COLOR_RED) or x:IsColor(COLOR_BLUE) or x:IsColor(COLOR_GREEN)) end,nil)
    Duel.SetSelectCheck(function(sg) return s.assign(sg,cols) end)
    local sg=Duel.SelectCards(tp,signi,0,3)
    if sg:GetCount()>0 then
      Duel.RevealCards(sg)
      Duel.SendToHand(sg)
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
-- 고른 카드마다 서로 다른 색을 하나씩 맞출 수 있는가
function s.assign(sg,cols)
  local list={}
  for x in sg:Iter() do list[#list+1]=x end
  local used={}
  local function go(i)
    if i>#list then return true end
    for k,col in ipairs(cols) do
      if not used[k] and list[i]:IsColor(col) then
        used[k]=true
        if go(i+1) then return true end
        used[k]=false
      end
    end
    return false
  end
  return go(1)
end
